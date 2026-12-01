# The system half of the laptop: what elementary does with apt, sudo and
# systemd today. Only used on NixOS; until then these stay as mise tasks.
{ pkgs, ... }:
{
  # was system:inotify
  boot.kernel.sysctl = {
    "fs.inotify.max_user_watches" = 1048576;
    "fs.inotify.max_user_instances" = 1024;
  };

  # was dev:docker, dev:tailscale, system:ssh-server
  virtualisation.docker.enable = true;
  services.tailscale.enable = true;
  services.openssh.enable = true;

  # was system:niri (built from source on elementary)
  programs.niri.enable = true;
  programs.xwayland.enable = true;

  networking.networkmanager.enable = true;
  programs.zsh.enable = true;

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [ "@wheel" ];
  }
  // import ../caches.nix;
  nixpkgs.config.allowUnfree = true;
}
