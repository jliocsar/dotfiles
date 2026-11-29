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
}
