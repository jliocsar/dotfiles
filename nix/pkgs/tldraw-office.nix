# tldraw's desktop app, formerly tldraw-offline (the old .deb URL 404s now).
{
  lib,
  appimageTools,
  fetchurl,
}:
let
  pname = "tldraw-office";
  version = "1.25.0";
  src = fetchurl {
    url = "https://github.com/tldraw/tldraw-office/releases/download/v${version}/tldraw-office-linux-x86_64.AppImage";
    hash = "sha256-HE+jq4l2LBJjd5Zq4HvHOp4QsxmkVnoUPFpY1+kSHVY=";
  };
  extracted = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    # Named like the .deb's entry (tldraw-offline.desktop): mimeapps.list's tldraw-offline:// handler names it.
    for d in ${extracted}/*.desktop; do
      install -Dm644 "$d" $out/share/applications/tldraw-offline.desktop
      substituteInPlace $out/share/applications/tldraw-offline.desktop \
        --replace-quiet 'Exec=AppRun' "Exec=$out/bin/tldraw-office"
      break
    done
    cp -r ${extracted}/usr/share/icons $out/share/ 2>/dev/null || true
  '';

  meta = {
    homepage = "https://github.com/tldraw/tldraw-office";
    mainProgram = "tldraw-office";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
