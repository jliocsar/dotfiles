# Paper desktop, with the same patch dev:paper applies: drop the Windows-style
# titleBarOverlay that paints min/max/close over its toolbar. If the patch
# stops matching, the build fails instead of installing a broken app.
# The download URL isn't versioned, so a new release shows up as a hash
# mismatch. nix/bump/paper.sh moves version + hash together, every day in CI.
{
  lib,
  appimageTools,
  fetchurl,
  python3,
  runCommand,
}:
let
  pname = "paper";
  version = "0.5.20";

  src = fetchurl {
    url = "https://download.paper.design/linux/appImage";
    name = "paper-desktop-${version}.AppImage";
    hash = "sha256-310GjeGf1s0ZLbnBHg5KMlN49JilRkS6+ESTN52y9qU=";
  };

  extracted = appimageTools.extract { inherit pname version src; };

  patched = runCommand "${pname}-${version}-patched" { nativeBuildInputs = [ python3 ]; } ''
    cp -r ${extracted} $out
    chmod -R u+w $out
    python3 -I ${./paper-patch.py} $out/resources/app.asar
  '';
in
appimageTools.wrapAppImage {
  inherit pname version;
  src = patched;

  extraInstallCommands = ''
    install -Dm644 ${patched}/.DirIcon $out/share/icons/hicolor/512x512/apps/paper.png 2>/dev/null \
      || install -Dm644 $(readlink -f ${patched}/.DirIcon) $out/share/icons/hicolor/512x512/apps/paper.png
    mkdir -p $out/share/applications
    cat > $out/share/applications/paper.desktop <<EOF
    [Desktop Entry]
    Type=Application
    Name=Paper
    Comment=Paper Desktop
    Exec=env ELECTRON_OZONE_PLATFORM_HINT=wayland $out/bin/paper --no-sandbox %U
    Icon=paper
    Terminal=false
    StartupWMClass=paper-desktop
    MimeType=x-scheme-handler/paper;
    Categories=Graphics;Utility;
    EOF
  '';

  meta = {
    homepage = "https://paper.design";
    mainProgram = "paper";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
