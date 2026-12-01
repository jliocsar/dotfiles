# Standalone home-manager only: once a day, switch to whatever is on main.
# A GitHub Action bumps flake.lock on main every morning, so this is how the
# laptop gets new packages without anyone running a command.
# It builds from GitHub, not from ~/.dotfiles, so a dirty checkout never
# blocks it and it never rewrites the checkout's flake.lock.
# On NixOS this stays off: system.autoUpgrade does the same job there.
{ ... }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.autoUpdate;
in
{
  options.dotfiles.autoUpdate = {
    enable = lib.mkEnableOption "a daily home-manager switch to the latest config on main";
    flake = lib.mkOption {
      type = lib.types.str;
      default = "github:jliocsar/dotfiles#${config.home.username}@laptop";
      description = "Flake output to switch to.";
    };
    when = lib.mkOption {
      type = lib.types.str;
      default = "*-*-* 10:00";
      description = "systemd OnCalendar for the switch (local time).";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.user.services.home-manager-auto-update = {
      Unit = {
        Description = "home-manager switch to ${cfg.flake}";
        # Never restart this unit mid-switch because the switch changed it.
        X-SwitchMethod = "keep-old";
      };
      Service = {
        Type = "oneshot";
        # nix lives here on a non-NixOS box (official multi-user installer).
        Environment = "PATH=${
          lib.makeBinPath [
            pkgs.coreutils
            pkgs.git
          ]
        }:/nix/var/nix/profiles/default/bin:/run/current-system/sw/bin";
        # --refresh: always fetch main, not a cached copy of it.
        ExecStart = "${lib.getExe pkgs.home-manager} switch --refresh --flake ${cfg.flake}";
        Nice = 10;
        IOSchedulingClass = "idle";
      };
    };

    systemd.user.timers.home-manager-auto-update = {
      Unit.Description = "daily home-manager switch";
      Timer = {
        OnCalendar = cfg.when;
        # Missed while the laptop was off or asleep: run at the next boot.
        Persistent = true;
        RandomizedDelaySec = "15m";
      };
      Install.WantedBy = [ "timers.target" ];
    };
  };
}
