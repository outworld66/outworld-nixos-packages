{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  patchelf,
  atk,
  cairo,
  gdk-pixbuf,
  glib,
  gmp,
  gobject-introspection,
  gst_all_1,
  gtk3,
  gsettings-desktop-schemas,
  imagemagick,
  ffmpeg,
  pango,
  zlib,
}:

let
  version = "6.0.1.0";
  # The GUI preview plays video through GStreamer; ffmpeg alone is not enough.
  gstPath = lib.makeSearchPath "lib/gstreamer-1.0" (
    with gst_all_1;
    [
      gstreamer
      gst-plugins-base
      gst-plugins-good
      gst-libav
    ]
  );
  # The GHC bindist links against the GTK3/GStreamer runtime without hash
  # suffixes in DT_NEEDED (SONAME names), which autoPatchelf cannot resolve;
  # the classic LD_LIBRARY_PATH wrapper matches upstream's own launch setup.
  libPath = lib.makeLibraryPath [
    atk
    cairo
    gdk-pixbuf
    glib
    gmp
    gobject-introspection
    gst_all_1.gst-plugins-base
    gst_all_1.gstreamer
    gtk3
    pango
    zlib
  ];
in
stdenv.mkDerivation {
  pname = "gifcurry";
  inherit version;

  # Upstream pins GHC 8.4.3 with exact gtk3/gi bindings (lts-12.14), which
  # cannot build against a modern toolchain; package the upstream release
  # bindist instead.
  src = fetchurl {
    url = "https://github.com/lettier/gifcurry/releases/download/${version}/gifcurry-linux-${version}.tar.gz";
    hash = "sha256-i+9oCQOzdJffvmq7QMCoh1puvn3+XbYgIr6UXKLPX8g=";
  };

  nativeBuildInputs = [
    makeWrapper
    patchelf
  ];

  # The bindist requests the generic FHS interpreter
  # /lib64/ld-linux-x86-64.so.2, which is the stub loader on NixOS; rewrite
  # it to the Nix glibc loader. The bundled Haskell libraries still resolve
  # at run time through the wrapper's LD_LIBRARY_PATH: their DT_NEEDED
  # entries are hashless SONAME names, which autoPatchelf cannot satisfy.
  postFixup = ''
    for tool in $out/libexec/gifcurry/bin/gifcurry_cli $out/libexec/gifcurry/bin/gifcurry_gui; do
      patchelf --set-interpreter ${lib.getLib stdenv.cc.libc}/lib/ld-linux-x86-64.so.2 "$tool"
    done
  '';

  # The bindist keeps its Haskell shared objects and data files under
  # libexec; binaries find them through the Gifcurry_* cabal variables.
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/libexec/gifcurry" "$out/bin"
    cp -r bin lib share "$out/libexec/gifcurry/"

    for tool in gifcurry_cli gifcurry_gui; do
      makeWrapper "$out/libexec/gifcurry/bin/$tool" "$out/bin/$tool" \
        --set Gifcurry_datadir "$out/libexec/gifcurry/share/x86_64-linux-ghc-8.4.3/Gifcurry-${version}" \
        --prefix LD_LIBRARY_PATH : "$out/libexec/gifcurry/lib/x86_64-linux-ghc-8.4.3:${libPath}" \
        --prefix GST_PLUGIN_PATH : "${gstPath}" \
        --prefix PATH : "${
          lib.makeBinPath [
            ffmpeg
            imagemagick
          ]
        }" \
        --prefix XDG_DATA_DIRS : "$out/share" \
        --prefix XDG_DATA_DIRS : "${gtk3}/share/gsettings-schemas/${gtk3.name}" \
        --prefix XDG_DATA_DIRS : "${gsettings-desktop-schemas}/share/gsettings-schemas/${gsettings-desktop-schemas.name}"
    done

    install -Dm644 share/applications/com.lettier.gifcurry.desktop \
      "$out/share/applications/com.lettier.gifcurry.desktop"
    install -Dm644 share/icons/hicolor/scalable/apps/com.lettier.gifcurry.svg \
      "$out/share/icons/hicolor/scalable/apps/com.lettier.gifcurry.svg"
    runHook postInstall
  '';

  meta = {
    description = "Haskell-built video editor and GIF maker (GUI, CLI and library)";
    homepage = "https://github.com/lettier/gifcurry";
    license = lib.licenses.bsd3;
    mainProgram = "gifcurry_gui";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
