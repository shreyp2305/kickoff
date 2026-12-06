#!/usr/bin/env bash
# Version numbering (D-002, docs/ci-guide.md). CI (ci.yml, release.yml) and people use this one script,
# so nobody does version math by hand.
#
#   tools/release/version.sh current            highest release: the highest vX.Y.Z tag reachable from main ("0.0.0" if none)
#   tools/release/version.sh next-dev           the number the next dev build gets: X.Y.(highest patch of any tag in X.Y + 1)
#   tools/release/version.sh next-release BUMP  the number the next release gets (BUMP = major | minor | patch)
#   tools/release/version.sh bump-of            reads one commit or PR message on stdin, prints major|minor|patch|none
#   tools/release/version.sh pending-bump [REF] strongest bump among main's commits that aren't released yet
#   tools/release/version.sh check-pr           PR check: env PR_TITLE, PR_BODY → what merging would release
#   tools/release/version.sh plan               release.yml: what to build, from the GitHub event (prints key=value lines)
#
# Rules (D-002):
#   - Bump from the squash commit: feat → minor; fix, perf → patch; docs, chore, ci, build, test, refactor,
#     style, revert → none. A line "Release: major|minor|patch|none" in the PR description overrides it.
#     Major only through that line ("!" in the title doesn't count).
#   - "Reachable from main" only works because merges are squash-only: branch commits (and dev tags) never land on main.
#
# Needs full history and all tags (CI: actions/checkout with fetch-depth: 0; by hand: git fetch origin --tags).
# Environment: MAIN_REF (default origin/main), VERSION_MAX (see below).
set -euo pipefail

MAIN_REF="${MAIN_REF:-origin/main}"

# Optional upper limit X.Y.Z for every version; each part is checked on its own. Empty = no limit.
# Projects that ship a Windows Installer (MSI) set the default to 255.255.65535, because the MSI ProductVersion is the
# version itself and Windows Installer allows at most 255.255.65535.
VERSION_MAX="${VERSION_MAX-}"

die() {
  if [[ -n "${GITHUB_ACTIONS:-}" ]]; then echo "::error::$*" >&2; else echo "version.sh: $*" >&2; fi
  exit 1
}
warn() {
  if [[ -n "${GITHUB_ACTIONS:-}" ]]; then echo "::warning::$*" >&2; else echo "version.sh: warning: $*" >&2; fi
}

# --- Versions and tags --------------------------------------------------------------------------------------------

VERSION_RE='^(0|[1-9][0-9]{0,8})\.(0|[1-9][0-9]{0,8})\.(0|[1-9][0-9]{0,8})$'

is_version() { [[ "$1" =~ $VERSION_RE ]]; }

check_limits() {
  [[ -n "$VERSION_MAX" ]] || return 0
  is_version "$VERSION_MAX" || die "VERSION_MAX '$VERSION_MAX' isn't X.Y.Z"
  local x y z mx my mz
  IFS=. read -r x y z <<<"$1"
  IFS=. read -r mx my mz <<<"$VERSION_MAX"
  ((x <= mx && y <= my && z <= mz)) || die "$1 is above the version limit $VERSION_MAX"
}

# All versions that have a vX.Y.Z tag (without the "v"), one per line. Extra args go to `git tag --list`.
# Anything that isn't exactly vX.Y.Z (v1.2, v1.2.3-rc1, ...) is ignored.
list_versions() {
  local tag
  git tag --list "$@" 'v*' | while IFS= read -r tag; do
    if is_version "${tag#v}"; then echo "${tag#v}"; fi
  done
}

max_version() { sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1; }

# Versions tagged on one commit.
versions_at() { list_versions --points-at "$1"; }

# Highest patch among all tags X.Y.* (branch tags included), optionally ignoring one version. -1 if none.
highest_patch() {
  local x="$1" y="$2" exclude="${3:-}"
  list_versions | awk -F. -v x="$x" -v y="$y" -v ex="$exclude" '
    $1 == x && $2 == y && $0 != ex { if (!found || $3 + 0 > max) max = $3 + 0; found = 1 }
    END { print (found ? max : -1) }'
}

require_ref() {
  git rev-parse --verify --quiet "$1^{commit}" >/dev/null || die "unknown ref '$1' (fetch first: git fetch origin --tags)"
}

cmd_current() {
  local ref="${1:-$MAIN_REF}" v
  require_ref "$ref"
  v="$(list_versions --merged "$ref" | max_version)"
  echo "${v:-0.0.0}"
}

# The next free patch in the current release's X.Y. Optional: a version to ignore (re-validating an existing dev tag).
cmd_next_dev() {
  local exclude="${1:-}" cur x y z hp
  cur="$(cmd_current)"
  IFS=. read -r x y z <<<"$cur"
  hp="$(highest_patch "$x" "$y" "$exclude")"
  ((hp >= z)) || hp=$z
  echo "$x.$y.$((hp + 1))"
}

cmd_next_release() {
  local bump="${1:-}" ref="${2:-$MAIN_REF}" cur x y z hp next
  cur="$(cmd_current "$ref")"
  IFS=. read -r x y z <<<"$cur"
  case "$bump" in
    major) next="$((x + 1)).0.0" ;;
    minor) next="$x.$((y + 1)).0" ;;
    patch)
      hp="$(highest_patch "$x" "$y")"
      ((hp >= z)) || hp=$z
      next="$x.$y.$((hp + 1))"
      ;;
    *) die "next-release needs major, minor, or patch, got '$bump'" ;;
  esac
  # Can't happen with this script's numbering; guards against hand-made tags.
  if git rev-parse --verify --quiet "refs/tags/v$next" >/dev/null; then die "tag v$next already exists"; fi
  echo "$next"
}

# --- Bump rule ------------------------------------------------------------------------------------------------------

TITLE_RE='^([a-z]+)(\([A-Za-z0-9._/-]+\))?(!)?: [^[:space:]]'
RELEASE_LINE_RE='^[Rr]elease:(.*)$' # any line starting with "Release:" must be valid, so a typo can't be silently ignored

rank() {
  case "$1" in none) echo 0 ;; patch) echo 1 ;; minor) echo 2 ;; major) echo 3 ;; *) echo -1 ;; esac
}
stronger() { if (($(rank "$1") >= $(rank "$2"))); then echo "$1"; else echo "$2"; fi; }

# bump_of_message MESSAGE MODE [LABEL]
#   MODE strict  (PR check): an invalid title or Release line is an error (exit 1).
#   MODE lenient (commits already on main): warn and carry on, so one bad commit can't block every later release.
bump_of_message() {
  local msg="${1//$'\r'/}" mode="$2" label="${3:-message}" title body line type bump override=""
  title="${msg%%$'\n'*}"
  body=""
  if [[ "$msg" == *$'\n'* ]]; then body="${msg#*$'\n'}"; fi

  local problem=""
  if [[ "$title" =~ $TITLE_RE ]]; then
    type="${BASH_REMATCH[1]}"
    case "$type" in
      feat) bump="minor" ;;
      fix | perf) bump="patch" ;;
      docs | chore | ci | build | test | refactor | style | revert) bump="none" ;;
      *) problem="unknown type '$type' in title '$title'" ;;
    esac
  else
    problem="title isn't Conventional Commits ('type(scope): summary'): '$title'"
  fi

  while IFS= read -r line; do
    [[ "$line" =~ $RELEASE_LINE_RE ]] || continue
    local value="${BASH_REMATCH[1]}"
    value="${value#"${value%%[![:space:]]*}"}" # trim leading
    value="${value%"${value##*[![:space:]]}"}" # and trailing whitespace
    case "$value" in
      major | minor | patch | none)
        if [[ -n "$override" && "$override" != "$value" ]]; then
          problem="${problem:+$problem; }conflicting Release: lines ('$override' and '$value')"
        fi
        override="$value"
        ;;
      *) problem="${problem:+$problem; }invalid 'Release: $value' (use major, minor, patch, or none)" ;;
    esac
  done <<<"$body"

  if [[ -n "$problem" ]]; then
    if [[ "$mode" == strict ]]; then die "$label: $problem"; fi
    warn "$label: $problem. Counting it as '${override:-${bump:-none}}'."
  fi
  echo "${override:-${bump:-none}}"
}

cmd_bump_of() { bump_of_message "$(cat)" strict; }

# Strongest bump among the commits on main's first-parent line since the last release tag. Normally just the
# newest merge; more if a release run was cancelled or failed and a later merge came in.
cmd_pending_bump() {
  local ref="${1:-$MAIN_REF}" last range sha best=none
  last="$(cmd_current "$ref")"
  if git rev-parse --verify --quiet "refs/tags/v$last" >/dev/null; then range="v$last..$ref"; else range="$ref"; fi
  while IFS= read -r sha; do
    best="$(stronger "$best" "$(bump_of_message "$(git log -1 --format=%B "$sha")" lenient "commit ${sha:0:12}")")"
  done < <(git rev-list --first-parent "$range")
  echo "$best"
}

# --- PR check -------------------------------------------------------------------------------------------------------

summary() {
  echo "$*"
  if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then echo "$*" >>"$GITHUB_STEP_SUMMARY"; fi
}

cmd_check_pr() {
  local title="${PR_TITLE:-}" body="${PR_BODY:-}" pr pending bump
  [[ -n "$title" ]] || die "PR_TITLE is empty"
  pr="$(bump_of_message "$title"$'\n'"$body" strict "PR")"
  pending="$(cmd_pending_bump)"
  bump="$(stronger "$pr" "$pending")"
  if [[ "$bump" == none ]]; then
    summary "Merging this releases nothing (bump: none)."
  else
    local next
    next="$(cmd_next_release "$bump")"
    check_limits "$next"
    summary "Merging this releases **v$next** (bump: $bump)."
  fi
  if [[ "$pending" != none ]]; then
    summary "Note: main already has unreleased changes (bump: $pending); this release includes them."
  fi
}

# --- release.yml plan -----------------------------------------------------------------------------------------------
# Reads GITHUB_EVENT_NAME, GITHUB_REF, GITHUB_SHA, and for manual runs INPUT_KIND (dev|test) and INPUT_CHANNEL
# (dev|release, test only). Prints: kind (release|dev|test|none), channel, version, tag, tag_exists, publish, reason.

emit() {
  local kind="$1" channel="$2" version="$3" tag="$4" tag_exists="$5" publish="$6" reason="$7"
  if [[ -n "$version" ]]; then check_limits "$version"; fi
  printf 'kind=%s\nchannel=%s\nversion=%s\ntag=%s\ntag_exists=%s\npublish=%s\nreason=%s\n' \
    "$kind" "$channel" "$version" "$tag" "$tag_exists" "$publish" "$reason"
}

on_main() { git merge-base --is-ancestor "$1" "$MAIN_REF"; }

plan_main() {
  local sha="$1" existing bump version
  existing="$(versions_at "$sha" | max_version)"
  if [[ -n "$existing" ]]; then
    emit release release "$existing" "v$existing" true true "re-run: $sha is already tagged v$existing"
    return
  fi
  bump="$(cmd_pending_bump "$sha")"
  if [[ "$bump" == none ]]; then
    emit none "" "" "" false false "nothing to release (bump: none)"
    return
  fi
  version="$(cmd_next_release "$bump" "$sha")"
  emit release release "$version" "v$version" false true "merge into main (bump: $bump)"
}

plan_dev_tag() {
  local tag="$1" version="${1#v}" commit expected
  is_version "$version" || die "tag '$tag' isn't vX.Y.Z"
  commit="$(git rev-parse "$tag^{commit}")"
  if on_main "$commit"; then
    die "$tag is on a main commit. Release tags come from CI when a PR merges (D-002). Remove it: git push origin :refs/tags/$tag"
  fi
  expected="$(cmd_next_dev "$version")"
  [[ "$version" == "$expected" ]] || die "$tag isn't the next free dev number (expected v$expected). Remove it: git push origin :refs/tags/$tag"
  emit dev dev "$version" "$tag" true true "dev tag on a branch commit"
}

plan_dispatch_dev() {
  local ref="$1" sha="$2" existing version
  [[ "$ref" == refs/heads/* ]] || die "a dev build needs a branch, not '$ref'"
  [[ "$ref" != refs/heads/main ]] || die "dev builds come from milestone branches; main makes releases when a PR merges"
  if on_main "$sha"; then die "${ref#refs/heads/} has no commits beyond main, so there's nothing new to build"; fi
  existing="$(versions_at "$sha" | max_version)"
  if [[ -n "$existing" ]]; then
    [[ "$existing" == "$(cmd_next_dev "$existing")" ]] ||
      die "this commit was already published as v$existing; push a new commit for a new dev build"
    emit dev dev "$existing" "v$existing" true true "re-run: $sha is already tagged v$existing"
    return
  fi
  version="$(cmd_next_dev)"
  emit dev dev "$version" "v$version" false true "manual dev build of ${ref#refs/heads/}"
}

cmd_plan() {
  local event="${GITHUB_EVENT_NAME:-}" ref="${GITHUB_REF:-}" sha="${GITHUB_SHA:-}"
  [[ -n "$event" && -n "$ref" && -n "$sha" ]] || die "plan needs GITHUB_EVENT_NAME, GITHUB_REF, and GITHUB_SHA"
  require_ref "$MAIN_REF"
  case "$event:$ref" in
    push:refs/heads/main) plan_main "$sha" ;;
    push:refs/tags/*) plan_dev_tag "${ref#refs/tags/}" ;;
    workflow_dispatch:*)
      case "${INPUT_KIND:-}" in
        dev) plan_dispatch_dev "$ref" "$sha" ;;
        test)
          local channel="${INPUT_CHANNEL:-dev}"
          [[ "$channel" == dev || "$channel" == release ]] || die "channel must be dev or release, got '$channel'"
          # The number the next dev build would get; nothing is tagged or published.
          emit test "$channel" "$(cmd_next_dev)" "" false false "test build, artifact only"
          ;;
        *) die "kind must be dev or test, got '${INPUT_KIND:-}'" ;;
      esac
      ;;
    *) die "no plan for event '$event' on '$ref'" ;;
  esac
}

# --- main -----------------------------------------------------------------------------------------------------------

command="${1:-}"
shift || true
case "$command" in
  current) cmd_current "$@" ;;
  next-dev) cmd_next_dev "$@" ;;
  next-release) cmd_next_release "$@" ;;
  bump-of) cmd_bump_of ;;
  pending-bump) cmd_pending_bump "$@" ;;
  check-pr) cmd_check_pr ;;
  plan) cmd_plan ;;
  *)
    awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"
    [[ "$command" == -h || "$command" == --help ]] || exit 2
    ;;
esac
