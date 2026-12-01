{
  lib,
  stdenvNoCC,
  fetchurl,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "mermaid-ascii";
  version = "1.6.2";

  src = fetchurl {
    url = "https://github.com/AlexanderGrooff/mermaid-ascii/releases/download/${finalAttrs.version}/mermaid-ascii_Linux_x86_64.tar.gz";
    hash = "sha256-6FIi1c7bOc/DRq8CoLaNLJBmPkfWUSzAQvp+uGa/KjA=";
  };

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    install -Dm755 mermaid-ascii $out/bin/mermaid-ascii
    runHook postInstall
  '';

  meta = {
    description = "Render mermaid diagrams as ASCII";
    homepage = "https://github.com/AlexanderGrooff/mermaid-ascii";
    license = lib.licenses.mit;
    mainProgram = "mermaid-ascii";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
