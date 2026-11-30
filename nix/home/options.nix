# Shared by links.nix and the modules that take a manifest entry over
# (dotfiles.exclude), so each works without the others: the Agent VMs import
# cli.nix but not links.nix.
{ config, lib, ... }:
{
  options.dotfiles = {
    links = lib.mkEnableOption "links from $HOME into the dotfiles checkout" // {
      default = true;
    };
    exclude = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Manifest paths a module now manages itself.";
    };
    dir = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/.dotfiles";
      description = "Where the dotfiles repo is checked out.";
    };
  };

  # A path a module took over still has the symlink `dotfiles.pl link` made,
  # and home-manager won't clobber it. Drop it, but only when it points into
  # our own dotstorage: anything else stays and the switch stops, as usual.
  config.home.activation.dropOldDotfileLinks = lib.hm.dag.entryBefore [ "checkLinkTargets" ] (
    lib.concatMapStrings (path: ''
      p=${lib.escapeShellArg "${config.home.homeDirectory}/${path}"}
      if [[ -L "$p" && "$(readlink "$p")" == ${lib.escapeShellArg "${config.dotfiles.dir}/dotstorage/"}* ]]; then
        run rm $VERBOSE_ARG "$p"
      fi
    '') config.dotfiles.exclude
  );
}
