# Coding-agent CLIs, from numtide's llm-agents.nix (bumped daily, cached).
{ inputs, ... }:
{ pkgs, ... }:
let
  llm = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages = with llm; [
    agent-browser
    amp
    claude-code
    codex
    droid # was ~/.local/bin (Factory)
    herdr
    hunk # was npm:hunkdiff
    pi
    plannotator
    sandbox-runtime # `srt`
    terminal-browser # was dev:terminal-browser
  ];
}
