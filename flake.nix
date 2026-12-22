{
  description = "jliocsar's machines: home-manager on any Linux now, the same modules on NixOS later";

  # llm-agents.nix builds its packages in numtide's cache; without this every
  # agent CLI compiles locally.
  nixConfig = {
    extra-substituters = [ "https://cache.numtide.com" ];
    extra-trusted-public-keys = [ "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Not following our nixpkgs on purpose: its cache only hits on its own pin.
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";
      lib = nixpkgs.lib;
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };

      # Home modules close over this flake, so a consumer (jliocsar/iac, a
      # NixOS host) imports them as-is: no overlays, no specialArgs.
      homeModule = path: import path { inherit self inputs; };

      # A standalone home-manager config for any user on a non-NixOS box.
      mkHome =
        {
          username,
          base ? [ self.homeModules.default ],
          modules ? [ ],
        }:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules =
            base
            ++ [
              {
                home.username = username;
                home.homeDirectory = "/home/${username}";
                home.stateVersion = "26.05";
                targets.genericLinux.enable = true;
                # nixos-unstable runs a release ahead of home-manager master; expected.
                home.enableNixpkgsReleaseCheck = false;
                # ~/.config/nix/nix.conf: the daily timer (and any plain nix
                # command) uses numtide's cache without --accept-flake-config.
                # Works because the user is in the daemon's trusted-users.
                nix.package = pkgs.nix;
                nix.settings = import ./nix/caches.nix;
              }
            ]
            ++ modules;
        };

      # The switch in stages: each adds a group to the one before, the last stage is the full config.
      # No `update` module in them, so the daily timer can't jump a stage to the full config.
      #   jliocsar@laptop-1 / nixtest-1   cli shell git links
      #   jliocsar@laptop-2 / nixtest-2   + langs
      #   jliocsar@laptop-3 / nixtest-3   + agents
      stages =
        let
          one = with self.homeModules; [
            cli
            shell
            git
            links
          ];
          two = one ++ [ self.homeModules.langs ];
        in
        {
          "1" = one;
          "2" = two;
          "3" = two ++ [ self.homeModules.agents ];
        };
      staged =
        username: prefix:
        lib.mapAttrs' (
          n: base:
          lib.nameValuePair "${prefix}${n}" (mkHome {
            inherit username base;
          })
        ) stages;
    in
    {
      homeModules = {
        cli = homeModule ./nix/home/cli.nix;
        shell = homeModule ./nix/home/shell.nix;
        git = homeModule ./nix/home/git.nix;
        langs = homeModule ./nix/home/langs.nix;
        agents = homeModule ./nix/home/agents.nix;
        links = homeModule ./nix/home/links.nix;
        desktop = homeModule ./nix/home/desktop.nix;
        update = homeModule ./nix/home/update.nix;
        # Everything the laptop runs.
        default = {
          imports = with self.homeModules; [
            cli
            shell
            git
            langs
            agents
            links
            desktop
            update
          ];
        };
      };

      nixosModules.system = ./nix/nixos/system.nix;

      # The laptop today: elementary OS + standalone home-manager.
      homeConfigurations = {
        "jliocsar@laptop" = mkHome {
          username = "jliocsar";
          # Off: a switch only runs when someone runs it. Turning it on switches to main every day at 10:00,
          # unattended, and the disk needs room for each new generation.
          modules = [ { dotfiles.autoUpdate.enable = false; } ];
        };
        # A throwaway user for the full-home test (lab VM, or a test user on the laptop).
        nixtest = mkHome { username = "nixtest"; };
        # The desktop half alone, for a test user on a disk that can't hold the full home at once.
        nixtest-desktop = mkHome {
          username = "nixtest";
          base = with self.homeModules; [
            links
            desktop
          ];
        };
      }
      // staged "jliocsar" "jliocsar@laptop-"
      // staged "nixtest" "nixtest-";

      # The laptop after the NixOS install. Built by `nix flake check`, never applied yet.
      nixosConfigurations.laptop = lib.nixosSystem {
        inherit system;
        specialArgs = { inherit self inputs; };
        modules = [ ./nix/nixos/laptop ];
      };

      packages.${system} = import ./nix/pkgs { inherit pkgs; };

      # Every package the laptop's home installs, on PATH, plus `parity`.
      # Nothing in $HOME changes: `nix develop .#parity`, then `parity`.
      devShells.${system}.parity = pkgs.mkShellNoCC {
        packages = self.homeConfigurations."jliocsar@laptop".config.home.packages ++ [
          (pkgs.writeShellApplication {
            name = "parity";
            runtimeInputs = [ pkgs.gawk ];
            text = ''
              exec bash ${./nix/parity/parity.sh} ${./nix/parity/tools.tsv} "$@"
            '';
          })
        ];
      };

      checks.${system} = {
        home = self.homeConfigurations."jliocsar@laptop".activationPackage;
        nixos-laptop = self.nixosConfigurations.laptop.config.system.build.toplevel;
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
