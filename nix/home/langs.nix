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
  ];
}
