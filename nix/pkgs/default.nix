# Tools nixpkgs and llm-agents.nix don't have. Drop one here when it lands upstream.
{ pkgs }:
let
  npmCli = pkgs.callPackage ./npm-cli.nix { };
in
{
  mermaid-ascii = pkgs.callPackage ./mermaid-ascii.nix { };
  nub = pkgs.callPackage ./nub.nix { };
  plannotator = pkgs.callPackage ./plannotator.nix { };
  tigris = pkgs.callPackage ./tigris.nix { };

  # desktop
  bb = pkgs.callPackage ./bb.nix { };
  hex = pkgs.callPackage ./anomaly.nix {
    pname = "hex";
    version = "3.5.2";
    sha256 = "785cb502bb556865cda6da9eecb41a52f50734ecef3dfbde99155f776d7f3462";
  };
  hokum = pkgs.callPackage ./anomaly.nix {
    pname = "hokum";
    version = "0.1.3";
    sha256 = "11424e2b2d4f9b19defcc6eebde0725bc589637776383d701648eacff70dabd0";
  };
  paper = pkgs.callPackage ./paper.nix { };
  sf-pro = pkgs.callPackage ./sf-pro.nix { };
  tldraw-office = pkgs.callPackage ./tldraw-office.nix { };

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
