# zsh + oh-my-zsh. The laptop's ~/.zshrc stays the dotstorage one (links.nix);
# this only provides what it sources. Agent VMs import this one.
{ ... }:
{ pkgs, ... }:
{
  home.packages = with pkgs; [
    zsh
    fzf
    zoxide
  ];

  # Read-only store copy, so point oh-my-zsh's cache elsewhere and keep it from
  # trying to update itself.
  home.file.".oh-my-zsh".source = "${pkgs.oh-my-zsh}/share/oh-my-zsh";
  home.sessionVariables = {
    ZSH_CACHE_DIR = "$HOME/.cache/oh-my-zsh";
    DISABLE_AUTO_UPDATE = "true";
  };
}
