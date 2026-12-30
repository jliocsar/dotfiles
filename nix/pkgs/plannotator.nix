# The release binary and, as `.plugin`, Claude Code's plugin from the same release. The laptop and the Agent VMs
# (jliocsar/iac nixos/modules/agent-vm/plannotator.nix) both take them from here.
# Its own pin because llm-agents lags its releases by a day or so. nix/bump/plannotator.sh moves it, every day in CI.
{
  stdenvNoCC,
  fetchurl,
  fetchFromGitHub,
}:
let
  version = "0.29.59";
  binaryHash = "sha256-sx55acg343kER0w3/HxtvAF9G7NIJ0uzUWB/63LVWRA=";
  pluginHash = "sha256-ALE+8rRpuFuhCmyAyKC3r3YcA116sp/HLfnBtSaF5XA=";
in
# bun-compiled: stripping or patchelf would break its embedded bundle, so it stays as shipped.
stdenvNoCC.mkDerivation {
  pname = "plannotator";
  inherit version;
  src = fetchurl {
    url = "https://github.com/backnotprop/plannotator/releases/download/v${version}/plannotator-linux-x64";
    hash = binaryHash;
  };
  dontUnpack = true;
  dontStrip = true;
  dontPatchELF = true;
  installPhase = "install -Dm755 $src $out/bin/plannotator";
  # Its marketplace's `./apps/hook`, so the plugin itself is in apps/hook.
  passthru.plugin = fetchFromGitHub {
    owner = "backnotprop";
    repo = "plannotator";
    rev = "v${version}";
    sparseCheckout = [ "apps/hook" ];
    hash = pluginHash;
  };
  meta.mainProgram = "plannotator";
}
