# The desktop half: fonts, GUI apps, quickshell, user services and gsettings.
# Works on elementary (home-manager's genericLinux GPU setup) and on NixOS.
# niri itself stays on its source build until NixOS (nixos/system.nix).
{ self, inputs, ... }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  jc = self.packages.${system};
  llm = inputs.llm-agents.packages.${system};
in
{
  imports = [ ./options.nix ];

  # was system:fonts
  fonts.fontconfig.enable = true;

  # Undo elementary's system-wide bitmap rejection (70-no-bitmaps-except-emoji) so Cozette and GohuFont load:
  # nixpkgs ships them as bitmaps. Was a hand-made file on the laptop, in no repo.
  xdg.configFile."fontconfig/conf.d/70-yes-bitmaps.conf".text = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
    <fontconfig>
      <selectfont>
        <acceptfont>
          <pattern>
            <patelt name="scalable"><bool>false</bool></patelt>
          </pattern>
        </acceptfont>
      </selectfont>
    </fontconfig>
  '';

  home.packages = with pkgs; [
    # fonts
    inter
    ibm-plex
    lora
    nerd-fonts.symbols-only
    jc.sf-pro
    # the rest of ~/.fonts that nixpkgs has (JC 12-02); Space Mono, Charter and the display fonts stay as files
    ioskeley-mono.standard # the monospace font ("Ioskeley Mono", with ligatures)
    martian-mono
    geist-font
    comic-mono
    cozette
    departure-mono
    gohufont
    merriweather
    monaspace
    rubik
    source-serif

    # was dev:*, web:* (.deb / AppImage / vendor scripts)
    discord
    ente-auth
    ghostty
    ladybird
    obsidian
    quickshell # was system:quickshell (private Qt 6.11 + wayland header shim)
    zed-editor
    jc.bb # the AppImage (dev:bb); llm-agents' bb-app is only the web server
    jc.hex
    jc.hokum
    jc.paper
    jc.tldraw-office

    # on the laptop via apt or ~/.local, never in mise
    blender
    slack
    yt-dlp
    tmux # was built by hand into /opt/tmux
    vicinae # Mod+D; was an AppImage in /usr/local (its unit is below)
  ];

  # These two units pointed at /usr/local/bin/qs and mise's install dir; they
  # live here now, so they follow the nix packages.
  dotfiles.exclude = [
    ".config/systemd/user/quickshell.service"
    ".config/systemd/user/plannotator-inbox.service"
  ];

  systemd.user.services.quickshell = {
    Unit = {
      Description = "quickshell (bar + dock)";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      # The bar shells out to `claude` for the usage indicator.
      Environment = "PATH=${config.home.profileDirectory}/bin:%h/.local/bin:/usr/local/bin:/usr/bin:/bin";
      ExecStart = lib.getExe' pkgs.quickshell "qs";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # niri and every user unit get their PATH from systemd's user environment, which has no nix:
  # keybinds (hex dictation), launcher entries with bare names and services wouldn't find nix's binaries.
  # environment.d is read at login, so this lands on the next login after a switch.
  xdg.configFile."environment.d/20-nix-path.conf".text = ''
    PATH=$HOME/.nix-profile/bin:/nix/var/nix/profiles/default/bin:$PATH
  '';
  # Java GUIs (TLA+ toolbox, ...) draw blank under a non-reparenting WM like niri without it. Was a hand-made file.
  xdg.configFile."environment.d/java-awt.conf".text = "_JAVA_AWT_WM_NONREPARENTING=1\n";

  # A fresh home (a new machine, NixOS) has no inbox dir yet, and the unit's
  # WorkingDirectory must exist before it starts.
  systemd.user.tmpfiles.rules = [ "d %h/.plannotator/inbox 0700 - - -" ];

  systemd.user.services.plannotator-inbox = {
    Unit.Description = "Plannotator Inbox";
    Service = {
      Type = "exec";
      WorkingDirectory = "%h/.plannotator/inbox";
      # tailscale gets one publish attempt at start, so give it time to come up after boot.
      ExecStartPre = "-/bin/sh -c 'for i in $(seq 60); do tailscale status >/dev/null 2>&1 && exit 0; sleep 1; done; exit 1'";
      ExecStart = "${lib.getExe jc.plannotator} inbox --no-open";
      Restart = "on-failure";
      RestartSec = 3;
      SuccessExitStatus = "129 130 143";
      # The Inbox's in-app restart spawns its successor from inside this cgroup, then exits.
      # control-group would kill the successor.
      KillMode = "process";
    };
    Install.WantedBy = [ "default.target" ];
  };

  # julio's Obsidian vault (~/vault, github jliocsar/vault): commit what changed,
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

  # The .deb's `systemctl --user enable hokum.service` left a wants link to
  # /usr/lib's unit, right where home-manager enables its own. Drop only that one.
  # Same for vicinae's, which pointed into /usr/local/lib.
  home.activation.dropDebHokumLink = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    for unit in /usr/lib/systemd/user/hokum.service /usr/local/lib/systemd/user/vicinae.service; do
      p="$HOME/.config/systemd/user/graphical-session.target.wants/''${unit##*/}"
      if [[ -L "$p" && "$(readlink "$p")" == "$unit" ]]; then
        run rm $VERBOSE_ARG "$p"
      fi
    done
  '';

  # The hex .deb's own unit (/usr/lib/systemd/user/hex.service): the `hex` app needs it running.
  # Same name, so this one takes its place.
  systemd.user.services.hex = {
    Unit = {
      Description = "Hex background dictation";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
      StartLimitIntervalSec = 60;
      StartLimitBurst = 5;
    };
    Service = {
      Type = "notify";
      NotifyAccess = "main";
      ExecStart = "${lib.getExe jc.hex} service";
      EnvironmentFile = "-%h/.local/share/hex/session.env";
      Restart = "on-failure";
      RestartSec = 3;
      TimeoutStopSec = 30;
      UMask = "0077";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # vicinae's own unit, which pointed at /usr/local/bin/vicinae
  systemd.user.services.vicinae = {
    Unit = {
      Description = "Vicinae Launcher Daemon";
      Documentation = "https://docs.vicinae.com";
      After = [ "graphical-session.target" ];
      Requires = [ "dbus.socket" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${lib.getExe pkgs.vicinae} server --replace";
      ExecReload = "/bin/kill -HUP $MAINPID";
      Restart = "always";
      RestartSec = 60;
      KillMode = "process";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # was dev:hokum's `systemctl --user enable hokum.service`
  systemd.user.services.hokum = {
    Unit = {
      Description = "Hokum notification daemon";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = lib.getExe jc.hokum;
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # was system:settings. The io.elementary.* keys only matter while on Pantheon.
  dconf.settings = {
    "io/elementary/desktop/wingpanel/power".show-percentage = true;
    "io/elementary/dock".icon-size = 48;
    "io/elementary/wingpanel/keyboard" = {
      always-show-layout = true;
      capslock = true;
    };
    "io/elementary/desktop/wingpanel".scroll-to-switch-workspaces = true;

    # "Prevent Sleep" on by default: no auto-suspend, no idle screensaver.
    "org/gnome/settings-daemon/plugins/power" = {
      sleep-inactive-ac-type = "nothing";
      sleep-inactive-battery-type = "nothing";
    };
    "org/gnome/desktop/session".idle-delay = lib.hm.gvariant.mkUint32 0;
    "org/gnome/desktop/screensaver".idle-activation-enabled = false;

    "org/gnome/desktop/input-sources" = {
      sources = [
        (lib.hm.gvariant.mkTuple [
          "xkb"
          "us"
        ])
        (lib.hm.gvariant.mkTuple [
          "xkb"
          "br"
        ])
      ];
      xkb-options = [ "grp:alt_shift_toggle" ];
    };

    # GTK apps draw their own cursor from this key; niri uses elementary's.
    "org/gnome/desktop/interface".cursor-theme = "elementary";

    "org/gnome/desktop/wm/keybindings" = {
      begin-resize = [ "<Super><Shift>R" ];
      toggle-fullscreen = [ "<Super>w" ];
    };

    # Super+End / Super+Shift+End only; Super+0 goes to the tiling WM.
    "io/elementary/desktop/wm/keybindings" = {
      switch-to-workspace-last = [ "<Super>End" ];
      move-to-workspace-last = [ "<Super><Shift>End" ];
    };
    # The dock's Super+N launchers would steal workspace switching.
    "io/elementary/dock/keybindings" = lib.genAttrs (map (n: "launch-dock-${toString n}") (
      lib.range 1 9
    )) (_: lib.hm.gvariant.mkEmptyArray lib.hm.gvariant.type.string);
  };
}
