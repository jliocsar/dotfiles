#!/usr/bin/env bash
# Pin Paper to the release its download URL serves now. The URL isn't versioned, so once a new release is out the
# old pin can't be fetched any more. The version is only in the download's filename.
set -euo pipefail
cd "$(dirname "$0")/../.."

pin=nix/pkgs/paper.nix
url=$(sed -nE 's/^ *url = "(.*)";$/\1/p' "$pin")
old=$(sed -nE 's/^ *version = "(.*)";$/\1/p' "$pin")

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 3 -D "$tmp/headers" -o "$tmp/download" "$url"
new=$(sed -nE 's/^content-disposition:.*paper-desktop-([0-9]+(\.[0-9]+)+).*/\1/Ip' "$tmp/headers" | tail -n 1)
if [ -z "$new" ]; then
  echo "paper: no version in the download's filename" >&2
  exit 1
fi

hash=$(nix hash file --type sha256 "$tmp/download")
sed -i -E "s|^( *version = )\".*\";|\1\"$new\";|; s|^( *hash = )\".*\";|\1\"$hash\";|" "$pin"
# Into the store under the name the package fetches it by, so the build doesn't download it again.
mv "$tmp/download" "$tmp/paper-desktop-$new.AppImage"
nix-store --add-fixed sha256 "$tmp/paper-desktop-$new.AppImage" >/dev/null

if git diff --quiet -- "$pin"; then exit 0; fi
nix build --no-link -L .#paper
echo "paper $old -> $new"
