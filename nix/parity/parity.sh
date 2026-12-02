#!/usr/bin/env bash
# Prints one row per tool the laptop has today: is it on PATH from the nix
# store, and what version. Optional 2nd arg: `mise ls --current` output from
# the laptop, to show mise's version next to nix's.
# Exit code = how many tools are missing.
set -uo pipefail

tools=$1
mise_ls=${2:-}

missing=0
printf '%-28s %-8s %-22s %s\n' TOOL STATUS NIX MISE
while IFS=$'\t' read -r name cmd args; do
  [[ -z "$name" || "$name" == \#* ]] && continue

  want=""
  if [[ -n "$mise_ls" ]]; then
    want=$(awk -v n="$name" '$1 == n || $1 ~ ("[:/]" n "$") {print $2; exit}' "$mise_ls")
  fi

  path=$(command -v "$cmd" 2>/dev/null || true)
  if [[ -z "$path" ]]; then
    printf '%-28s %-8s %-22s %s\n' "$name" MISSING - "$want"
    missing=$((missing + 1))
    continue
  fi
  # ~/.nix-profile/bin and /etc/profiles/per-user/*/bin are symlinks into the store.
  if [[ "$(readlink -f "$path")" != /nix/store/* ]]; then
    printf '%-28s %-8s %-22s %s\n' "$name" NOT-NIX "$path" "$want"
    missing=$((missing + 1))
    continue
  fi

  got=ok
  if [[ "$args" != "-" ]]; then
    # shellcheck disable=SC2086
    got=$(timeout 20 "$cmd" $args 2>&1 </dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1)
    got=${got:-runs}
  fi
  printf '%-28s %-8s %-22s %s\n' "$name" ok "$got" "$want"
done <"$tools"

echo
if ((missing)); then
  echo "parity: $missing missing"
else
  echo "parity: all there"
fi
exit "$missing"
