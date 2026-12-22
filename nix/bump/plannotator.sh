#!/usr/bin/env bash
# Pin plannotator (binary and plugin) to its newest release that has been out for 2 days. Nobody looks at a bump
# before it reaches the Agent VMs, so the wait gives a bad release time to be noticed (JC, 2026-12-22).
# Never goes back: a pin moved by hand to something newer stays until the releases catch up.
# Needs gh, logged in or with GH_TOKEN.
set -euo pipefail
cd "$(dirname "$0")/../.."

pin=nix/pkgs/plannotator.nix
repo=backnotprop/plannotator
min_age_days=${PLANNOTATOR_MIN_AGE_DAYS:-2}

old=$(sed -nE 's/^ *version = "(.*)";$/\1/p' "$pin")
cutoff=$(date -u -d "$min_age_days days ago" +%Y-%m-%dT%H:%M:%SZ)
releases=$(gh api "repos/$repo/releases?per_page=100" \
  --jq ".[] | select((.draft or .prerelease) | not) | select(.published_at <= \"$cutoff\") | .tag_name")
new=$({ echo "$old"; grep -xE 'v[0-9]+(\.[0-9]+){2}' <<<"$releases" | sed 's/^v//'; } | sort -V | tail -n 1)
if [ "$new" = "$old" ]; then exit 0; fi

set_pin() { sed -i -E "s|^( *$1 = )\".*\";|\1\"$2\";|" "$pin"; }

# GitHub's own digest of the asset. The build below checks the download against it.
digest=$(gh api "repos/$repo/releases/tags/v$new" --jq '.assets[] | select(.name == "plannotator-linux-x64") | .digest')
set_pin version "$new"
set_pin binaryHash "$(nix hash convert --hash-algo sha256 --to sri "${digest#sha256:}")"

# The plugin is a sparse checkout with no published hash: build with a wrong one and take the right one from the error.
set_pin pluginHash "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
log=$(nix build --no-link .#plannotator-plugin 2>&1 || true)
plugin_hash=$(sed -nE 's/^ *got: *(sha256-[A-Za-z0-9+/=]+).*/\1/p' <<<"$log" | head -n 1)
if [ -z "$plugin_hash" ]; then
  echo "$log" >&2
  exit 1
fi
set_pin pluginHash "$plugin_hash"

nix build --no-link -L .#plannotator .#plannotator-plugin
echo "plannotator $old -> $new"
