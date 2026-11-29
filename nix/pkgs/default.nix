# Tools nixpkgs and llm-agents.nix don't have. Drop one here when it lands upstream.
{ pkgs }:
let
  npmCli = pkgs.callPackage ./npm-cli.nix { };
in
{
  mermaid-ascii = pkgs.callPackage ./mermaid-ascii.nix { };
  nub = pkgs.callPackage ./nub.nix { };
  tigris = pkgs.callPackage ./tigris.nix { };

  harkctl = npmCli {
    pname = "harkctl";
    dir = ./npm/harkctl;
    npmDepsHash = "sha256-G2p5zQjbOkzgOl36xEQr4gzyILVq5JHFEVdJFMth26A=";
  };
  portless = npmCli {
    pname = "portless";
    dir = ./npm/portless;
    npmDepsHash = "sha256-quKrh/7RMny73FaA6Wf4VipvwtRcoJYjHFOgP//pzQI=";
  };
  tot = npmCli {
    pname = "tot";
    dir = ./npm/tot;
    npmDepsHash = "sha256-lCUfl8UEfMjl7pAhvO+xt6UyeiIAPpzruW1d+zPtczE=";
  };
}
