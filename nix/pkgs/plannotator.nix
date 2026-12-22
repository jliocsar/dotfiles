# The release binary, pinned to the Agent VMs' version (jliocsar/iac nixos/modules/agent-vm/plannotator.nix):
# llm-agents lags its releases by a day or so. Bump both together.
# bun-compiled: stripping or patchelf would break its embedded bundle, so it stays as shipped.
{ stdenvNoCC, fetchurl }:
stdenvNoCC.mkDerivation rec {
  pname = "plannotator";
  version = "0.29.50";
  src = fetchurl {
    url = "https://github.com/backnotprop/plannotator/releases/download/v${version}/plannotator-linux-x64";
    hash = "sha256-FRYIQa6/YABsOiTK5E48bBVbGMGd+Ynbpx3BVRte/Fg=";
  };
  dontUnpack = true;
  dontStrip = true;
  dontPatchELF = true;
  installPhase = "install -Dm755 $src $out/bin/plannotator";
  meta.mainProgram = "plannotator";
}
