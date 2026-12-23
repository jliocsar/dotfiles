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
    hunk # was npm:hunkdiff
    opencode # @opencode/cli on npm (2.x); was ~/.opencode/bin (the curl installer)
    pi
    jc.plannotator # the release binary, same pin as the Agent VMs (nix/pkgs/plannotator.nix)
    sandbox-runtime # `srt`
    terminal-browser # was dev:terminal-browser
  ];
}
