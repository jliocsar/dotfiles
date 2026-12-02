# bb desktop, the AppImage dev:bb installs (llm-agents' bb-app is bb's web server, no window).
# Bump: version + hash from https://github.com/get-bb/bb/releases (desktop-v*, the x86_64 AppImage).
{
  lib,
  appimageTools,
  fetchurl,
}:
let
  pname = "bb";
  version = "0.50.1";

  src = fetchurl {
    url = "https://github.com/get-bb/bb/releases/download/desktop-v${version}/bb-${version}-x86_64.AppImage";
    hash = "sha256-cGPRh4F6uv9xCvq6A5vteJI+RkqQBqOSMf8E0XZECKg=";
  };

  extracted = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm644 $(readlink -f ${extracted}/.DirIcon) $out/share/icons/hicolor/512x512/apps/bb.png
    mkdir -p $out/share/applications
    # Without the hint it lands on XWayland. bb re-spawns itself through a supervisor that drops CLI flags,
    # so it has to be an inherited env var (same as dev:bb).
    cat > $out/share/applications/bb.desktop <<DESKTOP
    [Desktop Entry]
    Type=Application
    Name=bb
    Exec=env ELECTRON_OZONE_PLATFORM_HINT=wayland $out/bin/bb %U
    Icon=bb
    Terminal=false
    StartupWMClass=bb-desktop
    Categories=Development;Utility;
    DESKTOP
  '';

  meta = {
    homepage = "https://github.com/get-bb/bb";
    mainProgram = "bb";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
