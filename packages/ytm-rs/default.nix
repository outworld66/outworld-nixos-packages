{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  dpkg,
  makeWrapper,
  wrapGAppsHook3,
  alsa-lib,
  dbus,
  glib-networking,
  gsettings-desktop-schemas,
  gst_all_1,
  gtk3,
  libGL,
  pulseaudio,
  vulkan-loader,
  wayland,
  libxkbcommon,
  webkitgtk_4_1,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
}:

let
  version = "0.5.0";
in
stdenv.mkDerivation {
  pname = "ytm-rs";
  inherit version;

  # Aeri (formerly ytm-rs). Repackaged upstream release binary, the same
  # artifact the official .deb/.rpm/AppImage are built from.
  src = fetchurl {
    url = "https://github.com/grapedjuice/ytm-rs/releases/download/v${version}/ytm-rs_${version}_amd64.deb";
    hash = "sha256-9QcSeLaj73rY36ak09OaNoDiCNFT7tOA1aaSOodkSkA=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  # Direct DT_NEEDED dependencies of the bundled binary.
  buildInputs = [
    alsa-lib
    dbus
    gtk3
    webkitgtk_4_1
    glib-networking
    gsettings-desktop-schemas
    # WebKitGTK plays sound through GStreamer; without the good plugins the
    # Google sign-in freezes at the captcha (upstream issue #625).
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    stdenv.cc.cc.lib
  ];

  # The app dlopen's the display stack; wrapGAppsHook3 builds the wrapper from
  # gappsWrapperArgs only (makeWrapperArgs is not read for a Rust binary).
  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : "${
        lib.makeLibraryPath [
          libGL
          libxkbcommon
          vulkan-loader
          wayland
          libx11
          libxcursor
          libxi
          libxrandr
        ]
      }"
      # Recognize song records with parec: the system's first, if it has one.
      --suffix PATH : "${lib.makeBinPath [ pulseaudio ]}"
    )
  '';

  sourceRoot = "usr";

  unpackPhase = ''
    ${dpkg}/bin/dpkg-deb -x "$src" .
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/lib/ytm-rs"
    mv lib/ytm-rs/ytm-rs "$out/bin/ytm-rs"
    # Deb.txt makes the app show release notes instead of self-updating.
    mv lib/ytm-rs/deb.txt "$out/lib/ytm-rs/deb.txt"
    install -Dm644 share/applications/ytm-rs.desktop "$out/share/applications/ytm-rs.desktop"
    install -Dm644 share/icons/hicolor/256x256/apps/ytm-rs.png "$out/share/icons/hicolor/256x256/apps/ytm-rs.png"
    runHook postInstall
  '';

  meta = {
    description = "Aeri, a native YouTube Music client in Rust with egui";
    homepage = "https://github.com/grapedjuice/ytm-rs";
    license = lib.licenses.gpl3Only;
    mainProgram = "ytm-rs";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
