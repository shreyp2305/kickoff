#!/usr/bin/env bash
# Sets one channel entry of the public version file that installed apps read for their update prompt
# (desktop apps from a private repo: docs/architecture.md, "Updates").
#
#   tools/release/update-manifest.sh FILE CHANNEL VERSION URL PUBLISHED
#
# - Creates FILE ({"schema": 1, "channels": {}}) if it doesn't exist.
# - Never moves an entry backwards: if the entry already has VERSION or a newer one, FILE is left untouched,
#   so a re-run or an old run finishing late can't downgrade anybody's update prompt.
# - Keeps every other field (installed apps may rely on them; the file may only grow).
# Prints "updated" or "unchanged".
set -euo pipefail

[[ $# -eq 5 ]] || { echo "usage: $0 FILE CHANNEL VERSION URL PUBLISHED" >&2; exit 2; }
file="$1" channel="$2" version="$3" url="$4" published="$5"

[[ "$channel" == dev || "$channel" == release ]] || { echo "channel must be dev or release, got '$channel'" >&2; exit 2; }
[[ "$version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || { echo "version must be X.Y.Z, got '$version'" >&2; exit 2; }
[[ "$url" == https://* ]] || { echo "url must be https, got '$url'" >&2; exit 2; }

current_json='{"schema": 1, "channels": {}}'
if [[ -f "$file" ]]; then current_json="$(cat "$file")"; fi

current="$(jq -r --arg c "$channel" '.channels[$c].version // ""' <<<"$current_json")"
if [[ -n "$current" ]]; then
  highest="$(printf '%s\n%s\n' "$current" "$version" | sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1)"
  if [[ "$current" == "$version" || "$highest" == "$current" ]]; then
    echo "unchanged"
    exit 0
  fi
fi

tmp="$(mktemp "$file.XXXXXX")"
jq --arg c "$channel" --arg v "$version" --arg u "$url" --arg p "$published" \
  '.channels[$c] = ((.channels[$c] // {}) + {version: $v, url: $u, published: $p})' <<<"$current_json" >"$tmp"
mv "$tmp" "$file"
echo "updated"
