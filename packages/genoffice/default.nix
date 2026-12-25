{
  stdenvNoCC,
  lib,
  fetchurl,
  dpkg,
  buildFHSEnv,
}:

let
  version = "0.15.549";

  src = fetchurl {
    url = "https://github.com/genspark-ai/genoffice/releases/download/v${version}/genoffice_${version}_amd64.deb";
    hash = "sha256-NYTgw078qUODzwhBmX+ythNwmU5FenaDE0zaeYx0D9Y=";
  };

  genoffice-unwrapped = stdenvNoCC.mkDerivation {
    pname = "genoffice-unwrapped";
    inherit version src;

    nativeBuildInputs = [ dpkg ];

    unpackPhase = ''
      runHook preUnpack
      dpkg-deb --extract "$src" .
      runHook postUnpack
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/opt"
      cp -a opt/GenOffice "$out/opt/"

      # Icons, desktop entry and MIME types from the deb package
      mkdir -p "$out/share"
      cp -a usr/share/icons usr/share/applications usr/share/mime "$out/share/"

      # Point the desktop entry at the FHS wrapper
      substituteInPlace "$out/share/applications/genoffice.desktop" \
        --replace-fail "/opt/GenOffice/genoffice" "genoffice"
      runHook postInstall
    '';

    dontStrip = true;
  };

  # Libraries needed by the Electron app and the headless CLI that shares
  # its Node runtime (ELECTRON_RUN_AS_NODE uses the same ELF stack).
  targetPkgs =
    pkgs: with pkgs; [
      # Chromium / Electron core
      nss
      nspr
      atk
      at-spi2-atk
      cups
      pango
      cairo
      expat
      fontconfig
      freetype
      gdk-pixbuf
      glib
      gtk3
      dbus
      udev

      # X11
      libx11
      libxcb
      libxcomposite
      libxdamage
      libxext
      libxfixes
      libxrandr
      libxrender
      libxtst
      libxscrnsaver
      xkeyboard_config

      # Audio
      alsa-lib

      # GPU / display
      mesa
      libgbm
      libdrm
      libGL
      libxkbcommon
      wayland

      # Electron extras (deb Depends)
      libnotify
      libsecret
    ];

  genoffice-gui = buildFHSEnv {
    name = "genoffice";
    inherit version;

    targetPkgs = targetPkgs;

    runScript = "${genoffice-unwrapped}/opt/GenOffice/genoffice";

    extraInstallCommands = ''
      cp -r ${genoffice-unwrapped}/share/. "$out/share/"
    '';

    passthru = {
      inherit genoffice-unwrapped;
      # Document CLI (create, convert, read, edit, render) running headless on
      # the app's bundled Node runtime. The launcher execs the app's Electron
      # binary with ELECTRON_RUN_AS_NODE, so it must run inside the same FHS
      # environment; calling the unwrapped launcher directly fails with the
      # NixOS ld.so stub error (the app also self-installs such a bare
      # ~/.local/bin/genoffice symlink, which needs removing once).
      cli = genoffice-cli;
    };

    meta = {
      description = "Open-source AI office suite with native docx, xlsx, pptx, pdf, html and markdown editors";
      homepage = "https://genoffice.ai/";
      license = lib.licenses.asl20;
      mainProgram = "genoffice";
      platforms = [ "x86_64-linux" ];
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    };
  };

  genoffice-cli = buildFHSEnv {
    name = "genoffice-cli";
    inherit version;

    targetPkgs = targetPkgs;

    runScript = "${genoffice-unwrapped}/opt/GenOffice/resources/cli/genoffice";

    meta = {
      description = "GenOffice document CLI (create, convert, read, edit, render)";
      homepage = "https://genoffice.ai/";
      license = lib.licenses.asl20;
      mainProgram = "genoffice-cli";
      platforms = [ "x86_64-linux" ];
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    };
  };
in
genoffice-gui
