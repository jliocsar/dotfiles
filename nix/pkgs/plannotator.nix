# The release binary, pinned to the Agent VMs' version (jliocsar/agents-machines modules/agent-vm/plannotator.nix):
# linking changed in 0.29.10 and llm-agents is behind. Bump both together.
# bun-compiled: stripping or patchelf would break its embedded bundle, so it stays as shipped.
{ stdenvNoCC, fetchurl }:
stdenvNoCC.mkDerivation rec {
  pname = "plannotator";
  version = "0.29.11";
  src = fetchurl {
    url = "https://github.com/backnotprop/plannotator/releases/download/v${version}/plannotator-linux-x64";
    hash = "sha256-TkLC4fc84SLtA0tud0Gw/UJ1rdAhIBe1ZXitjn8jCS4=";
  };
  dontUnpack = true;
  dontStrip = true;
  dontPatchELF = true;
  installPhase = "install -Dm755 $src $out/bin/plannotator";
  meta.mainProgram = "plannotator";
}
