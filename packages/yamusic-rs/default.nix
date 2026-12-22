{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  alsa-lib,
  fontconfig,
  freetype,
  libGL,
  wayland,
  libxkbcommon,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
  libxrender,
}:

let
  version = "1.2.2";
in
stdenv.mkDerivation {
  pname = "yamusic-rs";
  inherit version;

  # Building from source compiles Skia and a patched Slint (vendor/), so
  # package the upstream CI .deb, the same artifact the official
  # yamusic-rs-bin AUR package ships.
  src = fetchurl {
    url = "https://github.com/SpolzerMod/yamusic-rs/releases/download/v${version}/yamusic-rs_${version}-1_amd64.deb";
    hash = "sha256-vC54E2lKb6Z19Da8HFgpyfPzdV2OxEo/xVxgcy7TpwQ=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  # Direct DT_NEEDED dependencies; winit and the GL stack are dlopen'ed.
  buildInputs = [
    alsa-lib
    fontconfig
    freetype
    stdenv.cc.cc.lib
  ];

  # Wayland, X11, EGL and xkb are opened via dlopen at run time and are
  # invisible to autoPatchelf, so they go on LD_LIBRARY_PATH instead.
  runtimeLibs = lib.makeLibraryPath [
    libGL
    wayland
    libxkbcommon
    libx11
    libxcursor
    libxi
    libxrandr
    libxrender
  ];

  sourceRoot = "usr";

  unpackPhase = ''
    ar p "$src" data.tar.xz | tar -xJ
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -r bin share "$out"/
    rm -rf "$out/share/doc"
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram "$out/bin/yamusic-rs" --prefix LD_LIBRARY_PATH : "$runtimeLibs"
  '';

  meta = {
    description = "Unofficial native Yandex Music client on Rust and Slint, without Electron";
    homepage = "https://github.com/SpolzerMod/yamusic-rs";
    license = lib.licenses.gpl3Only;
    mainProgram = "yamusic-rs";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
