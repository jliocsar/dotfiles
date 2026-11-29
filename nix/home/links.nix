# Replaces `dotfiles.pl link`: every path in the repo's `dotfiles` manifest
# becomes a symlink from $HOME into the dotfiles checkout, not into the store,
# so editing a config in place still works like it does today.
{ ... }:
{
  config,
  lib,
  ...
}:
let
  cfg = config.dotfiles;
  manifest = lib.pipe (builtins.readFile ../../dotfiles) [
    (lib.splitString "\n")
    (map lib.trim)
    (lib.filter (line: line != "" && !lib.hasPrefix "#" line))
    (map (lib.removeSuffix "/"))
  ];
in
{
  options.dotfiles = {
    links = lib.mkEnableOption "links from $HOME into the dotfiles checkout" // {
      default = true;
    };
    dir = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/.dotfiles";
      description = "Where the dotfiles repo is checked out.";
    };
  };

  config = lib.mkIf cfg.links {
    home.file = lib.genAttrs manifest (path: {
      source = config.lib.file.mkOutOfStoreSymlink "${cfg.dir}/dotstorage/${path}";
    });
  };
}
