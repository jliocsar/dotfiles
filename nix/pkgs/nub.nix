{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "nub";
  version = "0.11.3";

  src = fetchurl {
    url = "https://github.com/nubjs/nub/releases/download/v${finalAttrs.version}/nub-linux-x64.tar.gz";
    hash = "sha256-NDCHnOYQkdmgF98fbiRZan01OXVgOeayFUNkOAxSb7g=";
  };

  sourceRoot = ".";
  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    find . -type f -perm -u+x -exec install -Dm755 {} $out/bin/ \;
    runHook postInstall
  '';

  meta = {
    homepage = "https://github.com/nubjs/nub";
    mainProgram = "nub";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
