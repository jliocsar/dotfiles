# Language toolchains, was mise [tools].
{ ... }:
{ pkgs, ... }:
{
  home.packages = with pkgs; [
    bun
    go
    nodejs_26 # mise's `node = "lts"`
    pnpm
    rustup # `rust = "stable"`: rustup fetches the toolchain on first use
    temurin-bin-25
    typescript-language-server
    uv
    yarn

    # dev tools that were hand-installed in ~/.local/bin and ~/.cargo/bin (JC 12-02). Here, not in cli.nix:
    # the Agent VMs import cli, and their disk pool is full.
    act
    ast-grep
    cargo-deny
    cargo-machete
    dua
    hyperfine
    just
    lazygit
    rsign2
    sprite # Fly.io Sprites CLI
    stripe-cli
    typst # the paperize skill
    yek
  ];
}
