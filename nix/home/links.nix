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
  imports = [ ./options.nix ];

  config = lib.mkIf cfg.links {
    home.file = lib.genAttrs (lib.subtractLists cfg.exclude manifest) (path: {
      source = config.lib.file.mkOutOfStoreSymlink "${cfg.dir}/dotstorage/${path}";
    });
  };
}
