# Moved here from jliocsar/agents-machines (now in jliocsar/iac) so the laptop and the VMs share it.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeBinaryWrapper,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "tigris";
  version = "3.20.0";

  src = fetchurl {
    url = "https://github.com/tigrisdata/storage/releases/download/%40tigrisdata%2Fcli%40${finalAttrs.version}/tigris-linux-x64.tar.gz";
    hash = "sha256-y6roxnxQOEdiRplrT3xsjuG8tOdXbOdNJ6n0kBgJONk=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    makeBinaryWrapper
  ];

  # A bun-compiled binary carries its program after the ELF; stripping drops it.
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 tigris-linux-x64 $out/bin/tigris
    wrapProgram $out/bin/tigris --set TIGRIS_NO_UPDATE_CHECK 1
    ln -s tigris $out/bin/t3
    runHook postInstall
  '';

  meta = {
    description = "Tigris object storage CLI";
    homepage = "https://github.com/tigrisdata/storage/tree/main/packages/cli";
    license = lib.licenses.mit;
    mainProgram = "tigris";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
