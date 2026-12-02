# Coding-agent CLIs, from numtide's llm-agents.nix (bumped daily, cached).
{ self, inputs, ... }:
{ pkgs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  llm = inputs.llm-agents.packages.${system};
  jc = self.packages.${system};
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
    jc.plannotator # the release binary, pinned with the Agent VMs' (nix/pkgs/plannotator.nix)
    sandbox-runtime # `srt`
    terminal-browser # was dev:terminal-browser
  ];
}
