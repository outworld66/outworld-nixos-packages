{
  lib,
  python3Packages,
  fetchFromGitHub,
  qt6,
}:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "niri-display-manager";
  version = "0.9.5";

  src = fetchFromGitHub {
    owner = "rickycbanks";
    repo = "niri_display_manager";
    tag = "v${finalAttrs.version}";
    hash = "sha256-AruRE6IaM6q3lh/O/TMp0HRKJenfY/9ecuEkKjTxw5w=";
  };

  pyproject = true;

  build-system = [ python3Packages.hatchling ];

  # The installed-layout fallback for the QML directory is hardcoded to
  # /usr/share upstream; point it into this derivation.
  postPatch = ''
    substituteInPlace src/niri_display_manager/main.py \
      --replace-fail /usr/share/niri-display-manager/qml $out/share/niri-display-manager/qml
  '';

  postInstall = ''
    mkdir -p $out/share/niri-display-manager
    cp -r qml $out/share/niri-display-manager/
    install -Dm644 packaging/io.github.rickycbanks.NiriDisplayManager.desktop \
      $out/share/applications/io.github.rickycbanks.NiriDisplayManager.desktop
    install -Dm644 assets/icons/niri-display-manager.svg \
      $out/share/icons/hicolor/scalable/apps/io.github.rickycbanks.NiriDisplayManager.svg
  '';

  nativeBuildInputs = [ qt6.wrapQtAppsHook ];

  # The Python wrapper hook would otherwise discard the Qt wrapper
  # arguments; feed them back in so QML import and plugin paths survive.
  makeWrapperArgs = [ "\${qtWrapperArgs[@]}" ];

  propagatedBuildInputs = [
    python3Packages.pyside6
    python3Packages.pyudev
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtwayland
  ];

  # Smoke-test that the QML-facing Python modules import in the built env.
  pythonImportsCheck = [ "niri_display_manager.main" ];

  meta = {
    description = "GUI display manager for the Niri Wayland window manager";
    homepage = "https://github.com/rickycbanks/niri_display_manager";
    license = lib.licenses.mit;
    mainProgram = "niri-display-manager";
    platforms = [ "x86_64-linux" ];
  };
})
