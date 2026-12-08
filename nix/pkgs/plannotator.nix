# The release binary, pinned to the Agent VMs' version (jliocsar/agents-machines modules/agent-vm/plannotator.nix):
# linking changed in 0.29.10 and llm-agents is behind. Bump both together.
# bun-compiled: stripping or patchelf would break its embedded bundle, so it stays as shipped.
{ stdenvNoCC, fetchurl }:
stdenvNoCC.mkDerivation rec {
  pname = "plannotator";
  version = "0.29.23";
  src = fetchurl {
    url = "https://github.com/backnotprop/plannotator/releases/download/v${version}/plannotator-linux-x64";
    hash = "sha256-+QSg52vC1HYerj16Sa9Gl1WkmN79Z7pgq8eHhbeKAcs=";
  };
  dontUnpack = true;
  dontStrip = true;
  dontPatchELF = true;
  installPhase = "install -Dm755 $src $out/bin/plannotator";
  meta.mainProgram = "plannotator";
}
