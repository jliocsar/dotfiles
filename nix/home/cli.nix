# Terminal tools: the old mise [tools] that aren't languages or agents, plus
# the user-facing half of base:packages. Agent VMs import this one.
{ self, ... }:
{ pkgs, ... }:
let
  jc = self.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  imports = [ ./options.nix ];

  # tlaplus ships `tlc`; the old wrapper points at mise's jar.
  dotfiles.exclude = [ ".local/bin/tlc" ];

  home.packages = with pkgs; [
    # was mise [tools]
    betterleaks
    cmake
    ente-cli
    fff-mcp
    flyctl
    infisical
    lazydocker
    luau
    mise # only for per-project mise.toml now (work repos)
    neovim
    tlaplus # ships `tlc`; replaces http:tla2tools + ~/.local/bin/tlc
    tree-sitter
    jc.mermaid-ascii
    jc.nub
    jc.portless
    jc.sidetone
    jc.tigris
    jc.tot

    # was base:packages (apt) and setup.sh
    curl
    file
    gh
    git
    graphviz
    imagemagick
    jq
    libsixel
    lua5_4
    nmap
    tldr
    wget
    xclip
    xsel
  ];
}
