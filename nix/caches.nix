# Binary caches every machine uses. llm-agents.nix builds its packages in
# numtide's cache; without it every agent CLI compiles locally.
{
  extra-substituters = [ "https://cache.numtide.com" ];
  extra-trusted-public-keys = [ "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" ];
}
