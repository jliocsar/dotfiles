# was base:git-config
{ ... }:
{ config, pkgs, ... }:
{
  programs.git = {
    enable = true;
    settings = {
      user.name = "jliocsar";
      user.email = "juliocesarmfo@gmail.com";
      init.defaultBranch = "main";
      pull.rebase = false;
      core.pager = "hunk pager";
      merge.conflictStyle = "zdiff3";
    };
  };

  # julio's Obsidian vault, on the laptop only (the Agent VMs don't import this module) (~/vault, github jliocsar/vault): commit what changed,
  # merge origin/main, push, every 5 min. Haiku writes the commit message.
  # A conflict keeps both versions (a "(conflict ... from remote)" copy) and
  # sends a toast; nothing is ever forced. Log: ~/.local/state/vault-sync.log.
  systemd.user.services.vault-sync = {
    Unit = {
      Description = "Sync the Obsidian vault with git";
      ConditionPathExists = "%h/vault/.git";
    };
    Service = {
      Type = "oneshot";
      # git and claude from nix, ssh through the gpg agent the user manager already has.
      Environment = "PATH=${config.home.profileDirectory}/bin:%h/.local/share/mise/shims:%h/.local/bin:/usr/local/bin:/usr/bin:/bin";
      ExecStart = "%h/.dotfiles/scripts/vault sync --timer";
      # 3 = a conflict was kept both ways: done, and already announced.
      SuccessExitStatus = "3";
      TimeoutStartSec = 180;
      Nice = 10;
    };
  };

  systemd.user.timers.vault-sync = {
    Unit.Description = "Sync the Obsidian vault every 5 min";
    Timer.OnCalendar = "*:0/5";
    Install.WantedBy = [ "timers.target" ];
  };
}
