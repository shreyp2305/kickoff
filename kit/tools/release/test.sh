#!/usr/bin/env bash
# Tests for version.sh and update-manifest.sh. Builds throwaway git repos and replays the D-002 example timeline.
# Run: tools/release/test.sh   (CI runs it in ci.yml)
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION_SH="$here/version.sh"
UPDATE_MANIFEST_SH="$here/update-manifest.sh"

failures=0
passes=0
pass() { passes=$((passes + 1)); }
fail() { failures=$((failures + 1)); echo "FAIL: $*" >&2; }

expect_eq() { # name expected actual
  if [[ "$2" == "$3" ]]; then pass; else fail "$1: expected '$2', got '$3'"; fi
}
expect_contains() { # name needle haystack
  if [[ "$3" == *"$2"* ]]; then pass; else fail "$1: expected to contain '$2', got '$3'"; fi
}
expect_fail() { # name command...   (must exit non-zero)
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then fail "$name: expected failure, but it succeeded"; else pass; fi
}

# Commands run inside the test repo, with GitHub's env vars cleared so CI's own values can't leak in.
v() { env -u GITHUB_ACTIONS -u GITHUB_STEP_SUMMARY MAIN_REF=main "$VERSION_SH" "$@" 2>/dev/null; }
plan() { # event ref sha [kind] [channel] → one "key=value" per line
  env -u GITHUB_ACTIONS -u GITHUB_STEP_SUMMARY MAIN_REF=main GITHUB_EVENT_NAME="$1" GITHUB_REF="$2" GITHUB_SHA="$3" \
    INPUT_KIND="${4:-}" INPUT_CHANNEL="${5:-}" "$VERSION_SH" plan 2>/dev/null
}
field() { sed -n "s/^$1=//p"; } # field KEY < plan output
plan_summary() { local out; out="$(plan "$@")" || return 1; echo "$(field kind <<<"$out") $(field version <<<"$out") $(field tag_exists <<<"$out") $(field publish <<<"$out")"; }
bump_of() { printf '%s' "$1" | v bump-of; }

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cd "$work"
git init -q -b main
git config user.name test
git config user.email test@example.invalid
git config commit.gpgsign false
git config tag.gpgsign false

commit() { git commit -q --allow-empty -m "$1"; git rev-parse HEAD; }

# ---------------------------------------------------------------------------------------------------------------
# Bump rule
# ---------------------------------------------------------------------------------------------------------------
expect_eq "feat → minor" minor "$(bump_of 'feat(m1): first feature (#2)')"
expect_eq "fix → patch" patch "$(bump_of 'fix: crash on start')"
expect_eq "perf → patch" patch "$(bump_of 'perf(desktop): faster grid')"
for t in docs chore ci build test refactor style revert; do
  expect_eq "$t → none" none "$(bump_of "$t: something")"
done
expect_eq "'!' doesn't make major" minor "$(bump_of 'feat!: new settings format')"
expect_eq "Release: major override" major "$(bump_of $'feat(m5): mvp (#6)\n\nSummary.\nRelease: major')"
expect_eq "Release: none override" none "$(bump_of $'feat: experiment\n\nRelease: none')"
expect_eq "Release: patch on docs" patch "$(bump_of $'docs: readme\n\nRelease: patch')"
expect_eq "CRLF body (GitHub PR text)" major "$(bump_of $'feat: x\r\n\r\nRelease: major\r\n')"
expect_eq "Release line with spaces" minor "$(bump_of $'fix: x\n\nRelease:   minor   ')"
expect_eq "same Release line twice is fine" minor "$(bump_of $'fix: x\nRelease: minor\nRelease: minor')"
expect_fail "invalid title" bump_of 'Add stuff'
expect_fail "unknown type" bump_of 'feature: stuff'
expect_fail "uppercase type" bump_of 'Feat: stuff'
expect_fail "no space after colon" bump_of 'feat:stuff'
expect_fail "invalid Release value" bump_of $'feat: x\n\nRelease: Major'
expect_fail "Release line with extra words" bump_of $'feat: x\n\nRelease: major please'
expect_fail "empty Release line" bump_of $'feat: x\n\nRelease:'
expect_fail "conflicting Release lines" bump_of $'feat: x\nRelease: major\nRelease: none'

# ---------------------------------------------------------------------------------------------------------------
# Timeline from D-002
# ---------------------------------------------------------------------------------------------------------------
m_init="$(commit 'docs: add project foundation docs and test fixtures')"
expect_eq "no tags: current" 0.0.0 "$(v current)"
expect_eq "no tags: next dev" 0.0.1 "$(v next-dev)"
expect_eq "no tags: pending bump" none "$(v pending-bump)"
expect_eq "docs commit on main: plan none" "none  false false" "$(plan_summary push refs/heads/main "$m_init")"

# M0 branch with dev tags v0.0.1, v0.0.2
git checkout -q -b m0-foundations
b1="$(commit 'build: skeleton')"
expect_eq "dispatch dev on m0" "dev 0.0.1 false true" "$(plan_summary workflow_dispatch refs/heads/m0-foundations "$b1" dev)"
git tag v0.0.1 "$b1"
expect_eq "dev tag v0.0.1 valid" "dev 0.0.1 true true" "$(plan_summary push refs/tags/v0.0.1 "$b1")"
expect_eq "re-dispatch on the tagged commit reuses v0.0.1" "dev 0.0.1 true true" "$(plan_summary workflow_dispatch refs/heads/m0-foundations "$b1" dev)"
b2="$(commit 'feat: version file')"
expect_eq "next dev after v0.0.1" 0.0.2 "$(v next-dev)"
git tag v0.0.2 "$b2"
expect_eq "dev tag v0.0.2 valid" "dev 0.0.2 true true" "$(plan_summary push refs/tags/v0.0.2 "$b2")"
expect_fail "re-running old v0.0.1 after v0.0.2 is refused" plan push refs/tags/v0.0.1 "$b1"
expect_fail "re-dispatching the old commit is refused" plan workflow_dispatch refs/heads/m0-foundations "$b1" dev
git tag v0.0.7 "$b2"
expect_fail "dev tag skipping numbers is refused" plan push refs/tags/v0.0.7 "$b2"
git tag -d v0.0.7 >/dev/null
expect_eq "dev tags don't count as releases" 0.0.0 "$(v current)"
expect_eq "test build plan" "test 0.0.3 false false" "$(plan_summary workflow_dispatch refs/heads/m0-foundations "$b2" test release)"
expect_eq "test build channel" release "$(plan workflow_dispatch refs/heads/m0-foundations "$b2" test release | field channel)"

# The PR check on m0, before the merge
out="$(env -u GITHUB_ACTIONS -u GITHUB_STEP_SUMMARY MAIN_REF=main PR_TITLE='feat(m0): foundations' PR_BODY='' "$VERSION_SH" check-pr 2>&1)"
expect_contains "PR check shows the release" "releases **v0.1.0** (bump: minor)" "$out"
out="$(env -u GITHUB_ACTIONS -u GITHUB_STEP_SUMMARY MAIN_REF=main PR_TITLE='docs: typo' PR_BODY='' "$VERSION_SH" check-pr 2>&1)"
expect_contains "PR check: docs releases nothing" "releases nothing" "$out"
expect_fail "PR check: bad title" env -u GITHUB_ACTIONS MAIN_REF=main PR_TITLE='M0 foundations' PR_BODY='' "$VERSION_SH" check-pr

# Squash merge: one new commit on main (branch commits never land there)
git checkout -q main
m_m0="$(commit $'feat(m0): foundations (#1)\n\nRepo, skeleton, CI, installer, version file.')"
expect_eq "merge feat(m0): plan" "release 0.1.0 false true" "$(plan_summary push refs/heads/main "$m_m0")"
git tag v0.1.0 "$m_m0"
expect_eq "re-run after tagging reuses v0.1.0" "release 0.1.0 true true" "$(plan_summary push refs/heads/main "$m_m0")"
expect_eq "current after the merge" 0.1.0 "$(v current)"
expect_fail "dev tag on a main commit is refused" plan push refs/tags/v0.1.0 "$m_m0"
expect_fail "dispatch dev on main is refused" plan workflow_dispatch refs/heads/main "$m_m0" dev
expect_eq "test build on main is allowed" "test 0.1.1 false false" "$(plan_summary workflow_dispatch refs/heads/main "$m_m0" test dev)"

# M1 dev builds v0.1.1 … v0.1.3
git checkout -q -b m1-first-feature
expect_fail "dispatch dev with no commits beyond main is refused" plan workflow_dispatch refs/heads/m1-first-feature "$m_m0" dev
for n in 1 2 3; do
  c="$(commit "feat: step $n")"
  expect_eq "M1 dev build $n" "dev 0.1.$n false true" "$(plan_summary workflow_dispatch refs/heads/m1-first-feature "$c" dev)"
  git tag "v0.1.$n" "$c"
done

# Hotfix on main while M1 is at v0.1.3 → v0.1.4, and M1 continues at v0.1.5
git checkout -q main
m_fix="$(commit 'fix: crash when the version file is empty (#2)')"
expect_eq "hotfix takes the next free patch" "release 0.1.4 false true" "$(plan_summary push refs/heads/main "$m_fix")"
git tag v0.1.4 "$m_fix"
expect_eq "M1 continues after the hotfix" 0.1.5 "$(v next-dev)"

# A docs merge releases nothing
m_docs="$(commit 'docs: fix a typo (#3)')"
expect_eq "docs merge" "none  false false" "$(plan_summary push refs/heads/main "$m_docs")"

# A feat merge whose release run failed, then a docs merge: the docs run releases the feat
m_feat="$(commit 'feat: something (#4)')"
m_docs2="$(commit 'docs: more (#5)')"
expect_eq "pending bump catches the unreleased feat" minor "$(v pending-bump)"
expect_eq "later run releases it" "release 0.2.0 false true" "$(plan_summary push refs/heads/main "$m_docs2")"
git tag v0.2.0 "$m_docs2"
expect_fail "re-running the older failed run can't reuse v0.2.0" plan push refs/heads/main "$m_feat"

# A commit on main that slipped past the PR check doesn't block later releases (lenient on main)
commit 'Update stuff' >/dev/null
m_ok="$(commit 'fix: real fix (#7)')"
expect_eq "bad title on main counts as none, later fix still releases" "release 0.2.1 false true" "$(plan_summary push refs/heads/main "$m_ok")"
git tag v0.2.1 "$m_ok"

# Major only through the Release line
m_major="$(commit $'feat(m5): mvp (#8)\n\nRelease: major')"
expect_eq "Release: major → 1.0.0" "release 1.0.0 false true" "$(plan_summary push refs/heads/main "$m_major")"
git tag v1.0.0 "$m_major"
expect_eq "next dev after 1.0.0" 1.0.1 "$(v next-dev)"

# Tags that aren't exactly vX.Y.Z are ignored
git tag v9.9 "$m_major"
git tag v9.0.0-rc1 "$m_major"
git tag v01.0.0 "$m_major"
git tag foo "$m_major"
expect_eq "odd tags ignored" 1.0.0 "$(v current)"
expect_fail "odd tag push refused" plan push refs/tags/v9.0.0-rc1 "$m_major"

# Version limit (VERSION_MAX; MSI projects use 255.255.65535)
git tag v1.255.0 "$m_major"
m_minor="$(commit 'feat: one too many (#9)')"
plan_msi() { VERSION_MAX=255.255.65535 plan "$@"; }
plan_unlimited() { VERSION_MAX='' plan_summary "$@"; }
expect_fail "with the MSI limit: minor above 255 refused" plan_msi push refs/heads/main "$m_minor"
expect_eq "without a limit: minor above 255 allowed" "release 1.256.0 false true" "$(plan_unlimited push refs/heads/main "$m_minor")"
expect_fail "a malformed VERSION_MAX is an error" env VERSION_MAX=255.255 MAIN_REF=main GITHUB_EVENT_NAME=push \
  GITHUB_REF=refs/heads/main GITHUB_SHA="$m_minor" "$VERSION_SH" plan

# Unknown events
expect_fail "pull_request event has no plan" plan pull_request refs/pull/1/merge "$m_minor"
expect_fail "dispatch without kind" plan workflow_dispatch refs/heads/main "$m_minor"

# ---------------------------------------------------------------------------------------------------------------
# update-manifest.sh (only in projects with a public version file for an update prompt)
# ---------------------------------------------------------------------------------------------------------------
if [[ -x "$UPDATE_MANIFEST_SH" ]]; then
mf="$work/manifest.json"
u() { "$UPDATE_MANIFEST_SH" "$mf" "$1" "$2" "https://example.invalid/releases/tag/v$2" "${3:-2026-12-05T00:00:00Z}"; }
expect_eq "creates the file" updated "$(u dev 0.0.1)"
expect_eq "schema 1" 1 "$(jq .schema "$mf")"
expect_eq "dev entry" 0.0.1 "$(jq -r .channels.dev.version "$mf")"
expect_eq "newer dev" updated "$(u dev 0.0.2)"
expect_eq "same version is a no-op" unchanged "$(u dev 0.0.2 2027-01-01T00:00:00Z)"
expect_eq "published kept on no-op" 2026-12-05T00:00:00Z "$(jq -r .channels.dev.published "$mf")"
expect_eq "older never overwrites" unchanged "$(u dev 0.0.1)"
expect_eq "numeric, not text, comparison" updated "$(u dev 0.0.10)"
expect_eq "release entry" updated "$(u release 0.1.0)"
expect_eq "dev untouched by release" 0.0.10 "$(jq -r .channels.dev.version "$mf")"
jq '.channels.release.notes = "kept" | .future = true' "$mf" >"$mf.tmp" && mv "$mf.tmp" "$mf"
u release 0.1.1 >/dev/null
expect_eq "unknown fields kept (entry)" kept "$(jq -r .channels.release.notes "$mf")"
expect_eq "unknown fields kept (top level)" true "$(jq -r .future "$mf")"
expect_fail "bad channel" u beta 0.2.0
expect_fail "bad version" u dev 0.2
expect_fail "http url" "$UPDATE_MANIFEST_SH" "$mf" dev 0.3.0 http://example.invalid 2026-12-05T00:00:00Z
fi

echo "tools/release tests: $passes passed, $failures failed"
((failures == 0))
