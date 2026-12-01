# The laptop once it runs NixOS: `nixos-install --flake .#laptop` after
# replacing hardware-configuration.nix with `nixos-generate-config`'s.
{
  self,
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    self.nixosModules.system
    inputs.home-manager.nixosModules.home-manager
  ];

  networking.hostName = "cyborg-15-a13v";
  time.timeZone = "America/Belem";

  users.users.jliocsar = {
    isNormalUser = true;
    shell = pkgs.zsh;
    extraGroups = [
      "wheel"
      "docker"
      "kvm"
      "networkmanager"
    ];
  };

  # The exact home the laptop runs today, now as part of the system.
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    users.jliocsar = {
      imports = [ self.homeModules.default ];
      home.stateVersion = "26.05";
      home.enableNixpkgsReleaseCheck = false;
    };
  };

  # The NixOS twin of the home's dotfiles.autoUpdate timer: every morning,
  # switch to what's on main (the daily lock bump included).
  system.autoUpgrade = {
    enable = true;
    flake = "github:jliocsar/dotfiles#laptop";
    dates = "10:00";
    randomizedDelaySec = "15min";
  };

  system.stateVersion = "26.05";
}
