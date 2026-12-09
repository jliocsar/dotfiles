# nix

The laptop's setup as a flake: home-manager on elementary OS now, the same
modules inside NixOS later, and the bits the Agent VMs share.

```
home/       home-manager modules (homeModules.*): cli, shell, git, langs, agents, links, desktop
nixos/      the future NixOS laptop (nixosConfigurations.laptop) + its system module
pkgs/       tools nixpkgs and llm-agents.nix don't have yet
parity/     the parity devshell: does nix give us everything mise does?
```

Nothing here is applied to the laptop yet; mise still runs it.

## Check it

```sh
nix flake check                       # builds the home and the NixOS laptop
nix develop .#parity -c parity        # every old mise/apt tool, from nix, on PATH
mise ls --current > /tmp/m && nix develop .#parity -c parity /tmp/m   # with mise's versions beside
```

## Try the whole home as a throwaway user

```sh
sudo useradd -m nixtest && sudo cp -r ~/.dotfiles ~nixtest/ && sudo chown -R nixtest: ~nixtest/.dotfiles
sudo -iu nixtest nix run github:nix-community/home-manager -- switch --flake ~/.dotfiles#nixtest
```

## Consumers

- jliocsar/iac (the Agent VMs) imports `homeModules.cli` and `homeModules.shell` (planned).
- NixOS install day: replace `nixos/laptop/hardware-configuration.nix` with
  `nixos-generate-config`'s, then `nixos-install --flake .#laptop`.
