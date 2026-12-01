# zsh + oh-my-zsh. The laptop's ~/.zshrc stays the dotstorage one (links.nix);
# this only provides what it sources. Agent VMs import this one.
{ ... }:
{ lib, pkgs, ... }:
{
  home.packages = with pkgs; [
    zsh
    fzf
    zoxide
  ];

  # Read-only store copy, so point oh-my-zsh's cache elsewhere and keep it from
  # trying to update itself.
  home.file.".oh-my-zsh".source = "${pkgs.oh-my-zsh}/share/oh-my-zsh";

  # The laptop has oh-my-zsh's own git clone there, and home-manager won't
  # replace a real directory. Move it aside (never delete it) on the first switch.
  home.activation.moveOldOhMyZsh = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    if [[ -d "$HOME/.oh-my-zsh" && ! -L "$HOME/.oh-my-zsh" ]]; then
      run mv $VERBOSE_ARG "$HOME/.oh-my-zsh" "$HOME/.oh-my-zsh.pre-nix"
    fi
  '';
  home.sessionVariables = {
    ZSH_CACHE_DIR = "$HOME/.cache/oh-my-zsh";
    DISABLE_AUTO_UPDATE = "true";
  };
}
