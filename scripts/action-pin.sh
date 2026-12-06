#!/usr/bin/env bash
# Prints the latest release of each GitHub Action as a pinned `uses:` value: owner/repo@<commit sha> # <tag>
#
#   scripts/action-pin.sh actions/checkout actions/setup-node ...
#
# For an action in a subfolder (gradle/actions/setup-gradle), pass the repo (gradle/actions) and add the path.
# Reads public data through the logged-in gh CLI.
set -euo pipefail

if (($# == 0)); then
  awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"
  exit 2
fi

for repo in "$@"; do
  tag="$(gh api "repos/$repo/releases/latest" --jq .tag_name)"
  sha="$(gh api "repos/$repo/commits/$tag" --jq .sha)" # resolves annotated tags to the commit
  echo "$repo@$sha # $tag"
done
