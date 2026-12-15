# was base:git-config
{ ... }:
{
  config,
  lib,
  pkgs,
  ...
}:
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

  # julio's Obsidian vault, on the laptop only (the Agent VMs don't import this module) (~/Vault, github jliocsar/vault): commit what changed,
  # merge origin/main, push, every 5 min. Haiku writes the commit message.
  # A conflict keeps both versions (a "(conflict ... from remote)" copy) and
  # sends a toast; nothing is ever forced. Log: ~/.local/state/vault-sync.log.
  systemd.user.services.vault-sync = {
    Unit = {
      Description = "Sync the Obsidian vault with git";
      ConditionPathExists = "%h/Vault/.git";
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

  # A fresh install gets the vault cloned to ~/Vault, so the timers above have
  # something to sync. `vault init` clones beside it and then renames, so a
  # failed or killed clone leaves nothing behind. It never touches a vault
  # that's already there (~/Vault, or an old ~/vault). No ssh key or network
  # yet: a warning, the switch goes on, and the next switch (or
  # `~/.dotfiles/scripts/vault init`) tries again.
  home.activation.cloneVault = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [[ ! -e "$HOME/Vault" && ! -d "$HOME/vault/.git" ]]; then
      run env \
        PATH="${
          lib.makeBinPath [
            pkgs.bash
            pkgs.coreutils
            pkgs.git
            pkgs.openssh
            pkgs.getent
            pkgs.hostname
          ]
        }:$PATH" \
        GIT_SSH_COMMAND="ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=15" \
        VAULT_DIR="$HOME/Vault" \
        ${pkgs.bash}/bin/bash ${../../scripts/vault} init \
        || warnEcho "couldn't clone jliocsar/vault into ~/Vault (no ssh key or network yet?): run ~/.dotfiles/scripts/vault init once it works"
    fi
  '';

  # Once a day, when vault-sync's conflict copies are waiting, one line with
  # their names in the captain's pinned inbox thread (poormans-captain's
  # lib/inbox-thread.sh). None waiting: no post. Log: the same vault-sync.log.
  systemd.user.services.vault-conflicts = {
    Unit = {
      Description = "Post the vault's waiting conflict copies to the captain thread";
      ConditionPathExists = "%h/Vault/.git";
    };
    Service = {
      Type = "oneshot";
      # git, jq, bun and plannotator, as for vault-sync.
      Environment = "PATH=${config.home.profileDirectory}/bin:%h/.local/share/mise/shims:%h/.local/bin:/usr/local/bin:/usr/bin:/bin";
      ExecStart = "%h/.dotfiles/scripts/vault-conflicts-daily";
      TimeoutStartSec = 120;
    };
  };

  # 10:00 local; Persistent catches a day the laptop slept through it.
  systemd.user.timers.vault-conflicts = {
    Unit.Description = "Post the vault's waiting conflict copies once a day";
    Timer = {
      OnCalendar = "*-*-* 10:00";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
