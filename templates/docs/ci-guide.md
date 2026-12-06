# Versions and `tools/release/version.sh`

How version numbers and tags are chosen, and what to expect from each action: merging a PR, pushing a tag, or pressing *Run workflow*. The rules come from **D-002**. The files are `tools/release/version.sh`, `.github/workflows/ci.yml` (tests), `.github/workflows/pr.yml` (the PR check), and `.github/workflows/release.yml` (plan → package → publish; architecture, "Build, release, and updates").

**Keep this in sync:** whenever one of those files changes, update this guide in the same change.

---

## 1. The model (D-002)
- Every version is `X.Y.Z` and every tag `vX.Y.Z`.
- **Where the tag sits decides the build:**

| Tag on… | Builds | On GitHub | {{Also}} | Tag created by |
|---|---|---|---|---|
| a milestone-branch commit | **{{App name}} Dev** | pre-release | {{e.g. preview deploy / nothing else}} | by hand (tag push), or CI (button `kind=dev`) |
| a `main` commit | **{{App name}}** | release | {{e.g. production deploy / registry publish}} | CI, when a PR merges. Never by hand. |

- {{How dev and release builds relate for users, e.g. "The two apps install side by side and never upgrade each other."}}
- **Patch numbers are one shared series.** Dev builds and releases both take the next free patch in `X.Y`.

`version.sh` is a calculator. It only **reads** git (tags and commit messages). It never creates tags or pushes; it prints answers, and the workflow acts on them.

## 2. Which tags count
Only tags that are exactly `vX.Y.Z` with no leading zeros. `v1.2`, `v1.0.0-rc1`, `v01.0.0`, and `foo` are ignored.

## 3. The building blocks
Run `git fetch origin --tags` first. The examples assume dev tags `v0.0.1`, `v0.0.2` on the M0 branch and no release yet.

| Command | Rule | Example |
|---|---|---|
| `current` | Highest counted tag that is **part of `main`'s history** (`git tag --merged origin/main`), or `0.0.0`. Squash merges keep branch commits, and so dev tags, off `main`. | `0.0.0` |
| `next-dev` | `X.Y` of `current`, then **highest patch any tag has used in that X.Y, + 1** | `0.0.3` |
| `next-release minor` | `X.(Y+1).0` | `0.1.0` |
| `next-release patch` | `X.Y.(highest patch any tag has used in X.Y, + 1)`: the shared series | `0.0.3` |
| `next-release major` | `(X+1).0.0` | `1.0.0` |
| `bump-of` | One PR or commit message on stdin → `major`/`minor`/`patch`/`none` (rules below) | `printf 'feat(m0): x' \| …` → `minor` |
| `pending-bump` | Strongest bump among **all commits on `main` since the last release tag** (normally just the newest merge) | `none` |

## 4. The bump rule (`bump-of`)
- **The title** must look like `type(scope): summary`. The scope is optional, and a `!` is allowed but changes nothing.
  - `feat` → **minor**.
  - `fix`, `perf` → **patch**.
  - `docs`, `chore`, `ci`, `build`, `test`, `refactor`, `style`, `revert` → **none**.
- **The override:** a line in the PR description starting with `Release:` must say exactly `major`, `minor`, `patch`, or `none` (lowercase), and it wins over the title.
  - It's the **only way to get `major`**, so `v1.0.0` is always a deliberate choice.
  - It also lets small non-fix changes ship as a patch, e.g. `chore: …` + `Release: patch`.
- **Strict vs lenient:**
  - **On a PR (strict):** a bad title, an unknown type, `Release: Major`, `Release: major please`, or two different `Release:` lines make the check fail.
  - **On commits already in `main` (lenient):** the same problems only produce a warning, and the commit counts as `none`. That way one bad merge can't block every later release.

## 5. `check-pr` (`pr.yml`, on every PR event)
1. Strictly parses the PR title and description. If they're invalid, the check goes red, and the ruleset on `main` blocks the merge (D-001).
2. bump = the stronger of (this PR's bump, `pending-bump`).
3. Prints "Merging this releases **vX.Y.Z** (bump: …)" or "Merging this releases nothing", plus a note if `main` already has unreleased changes.

## 6. `plan` (`release.yml`, first job)
It reads what started the run (`GITHUB_EVENT_NAME`, `GITHUB_REF`, `GITHUB_SHA`, and the button inputs) and prints the job outputs:
```
kind=release        release | dev | test | none
channel=release     which build: dev or release
version=0.1.0
tag=v0.1.0
tag_exists=false    false → publish creates the tag at the very end
publish=true        false → artifact download only (test) or nothing (none)
reason=merge into main (bump: minor)
```

| Started by | `plan` does |
|---|---|
| **Push to `main`** (a merge) | 1. Commit already tagged (a re-run)? → reuse that version.<br>2. Otherwise bump = `pending-bump`.<br>3. `none` → `kind=none`, and the run ends after plan.<br>4. Otherwise version = `next-release <bump>`. |
| **Tag push `vX.Y.Z`** | Fails unless all three hold: exactly `vX.Y.Z`; **not** on a `main` commit; equal to `next-dev` (ignoring this tag itself). Then `kind=dev`. |
| **Button, `kind=dev`** | Fails on `main`, on a non-branch, or on a branch with no commits beyond `main`. If the branch head is already tagged (a re-run), it reuses the tag, but only if that's still the newest dev number. Otherwise version = `next-dev`, and CI creates the tag. |
| **Button, `kind=test`** | version = `next-dev` (not used up), channel from the input, `publish=false`. |
| anything else | Fails. |

{{If VERSION_MAX is set in version.sh: "Every version is also checked against the limit `VERSION_MAX` (e.g. MSI: 255.255.65535)." Otherwise delete this line.}}

## 7. What to expect from each action
Starting from dev tags `v0.0.1`, `v0.0.2` on the M0 branch and no release:

| Action | Expect |
|---|---|
| Open PR **`feat(m0): foundations`** | PR check ✅ "Merging this releases **v0.1.0** (bump: minor)" |
| PR titled `M0 foundations` | PR check ❌ "title isn't Conventional Commits". The merge button stays blocked until the title is fixed. |
| PR description has `Release: Major` | PR check ❌ "invalid 'Release: Major'" |
| **Merge** `feat(m0): foundations` | plan → `release 0.1.0` → build → tag **v0.1.0** on `main` + GitHub release {{+ what else publish does}} |
| Merge `docs: …` | plan → `none`; package and publish are skipped; the run is green |
| After 0.1.0: push tag `v0.1.1` on the M1 branch | ✅ dev pre-release "{{App name}} Dev 0.1.1" |
| Push `v0.1.5` instead | ❌ "isn't the next free dev number (expected v0.1.1)". Nothing built; delete the tag. |
| Push a tag on a `main` commit | ❌ "… is on a main commit. Release tags come from CI when a PR merges". Nothing built. |
| Button `dev` on `m1-…` | ✅ CI picks `v0.1.x` and tags the branch head |
| Button `dev` on `main` | ❌ refused |
| Button `test` on any branch | Build artifact (kept 3 days), version = the next dev number, no tag |
| `fix:` merged while M1 has dev builds `v0.1.1`–`v0.1.3` | release **v0.1.4**; M1's next dev build becomes `v0.1.5` |
| A release run fails, then *Re-run failed jobs* | Same number: the tag only appears at the very end. |
| …or the next PR merges before the re-run | That run releases both, with the stronger bump. |
| Merge with a `Release: major` line | **v1.0.0** (from 0.x) |

## 8. Safety rails
- **Required checks:** the ruleset on `main` blocks a merge until `check` (tests) and `pr-title` pass, and refuses direct pushes (D-001).
- **One release run at a time** (`concurrency`), because the numbers are a single series.
- **No tag until the end:** the tag is created only after the tests and the build succeeded, so a failed run leaves no tag behind.
- **Never backwards:** an old dev tag can't be re-published once a newer one exists.
- **No loops:** tags created by CI don't start new runs (reference.md, GitHub).
- **Untrusted text:** PR titles and descriptions reach scripts only through `env:`, never through `${{ }}` inside `run:`, so a crafted title can't inject shell commands.

## 9. Trying it yourself
- **The building blocks:** `tools/release/version.sh current`, `next-dev`, `next-release minor`, `pending-bump`.
- **Check a title:** `printf 'fix: crash\n\nRelease: minor' | tools/release/version.sh bump-of` → `minor`.
- **Simulate CI's decision** without touching GitHub:
  ```bash
  GITHUB_EVENT_NAME=workflow_dispatch GITHUB_REF=refs/heads/m0-foundations \
    GITHUB_SHA=$(git rev-parse HEAD) INPUT_KIND=dev tools/release/version.sh plan
  ```
- **The full rulebook:** `tools/release/test.sh` replays the whole timeline above in throwaway repos. Reading it top to bottom shows every rule with an example.

## 10. For readers who know GitLab CI
| GitHub Actions | GitLab CI |
|---|---|
| a workflow file in `.github/workflows/` (several per repo) | `.gitlab-ci.yml` (one pipeline definition) |
| `on:` (push, pull_request, tags, `workflow_dispatch`) | `workflow: rules:` / `rules:` with `$CI_PIPELINE_SOURCE`, `$CI_COMMIT_TAG` |
| *Run workflow* with `inputs` | *Run pipeline* with variables / `spec: inputs` |
| job, `needs:`, `runs-on:` | job, `needs:`, `tags:` (runner selection) |
| a step `uses:` an action | a `script:` line or an included component |
| `outputs:` between jobs | dotenv report artifacts (`artifacts: reports: dotenv`) |
| `concurrency:` group | `resource_group:` |
| `secrets.NAME` | masked CI/CD variables |
| `GITHUB_TOKEN` | `CI_JOB_TOKEN` |
| `actions/upload-artifact` / `download-artifact` | `artifacts:` / `dependencies:` |
| GitHub release (`gh release create`) | GitLab release (`release:` keyword / `release-cli`) |
