# Installing the release kit (M0)

The kit (`kit/` in the kickoff repo, next to this `references/` folder) gives every project the same versioning and CI (D-002): Conventional Commits PR titles decide releases, CI picks the numbers, dev builds come from milestone branches, and releases from merges into `main`. Most of it doesn't depend on the stack. The stack-specific steps are marked `STACK:` and have a placeholder that fails on purpose until it's filled in.

| Kit file | Goes to | Stack-specific |
|---|---|---|
| `kit/tools/release/version.sh` | `tools/release/version.sh` | Only `VERSION_MAX` (MSI installers: `255.255.65535`) |
| `kit/tools/release/test.sh` | `tools/release/test.sh` | No |
| `kit/.github/workflows/ci.yml` | `.github/workflows/ci.yml` | Toolchain, check command |
| `kit/.github/workflows/pr.yml` | `.github/workflows/pr.yml` | No |
| `kit/.github/workflows/release.yml` | `.github/workflows/release.yml` | `APP_NAME`, toolchain, test, build, self-test, runner OS, publish extras |
| `kit/dotfiles/{gitignore,gitattributes,editorconfig}` | `.gitignore`, `.gitattributes`, `.editorconfig` | Stack lines at the end (copied at kickoff already) |

## Steps
Work on the `m0-foundations` branch and commit after each step.

1. **Copy** the files (`cp -p` keeps the executable bit). Replace `{{App name}}` in `release.yml`.
2. **Run the kit's own checks before changing anything:** `tools/release/test.sh` and `shellcheck --severity=warning tools/*/*.sh`. Both must pass, so later failures are yours, not the kit's.
3. **Fill in the `STACK:` slots** from [stacks.md](stacks.md):
   - the toolchain setup (identical in `ci.yml`, `release.yml` plan, and `release.yml` package);
   - the one command that builds and tests everything (the same one people run locally);
   - the build, with `$VERSION` and `$CHANNEL` baked in and the files to publish in `out/`;
   - the self-test of what was built;
   - the package runner OS;
   - publish extras (deploy, registry) and the secrets check in plan.

   Replace each placeholder (the `echo "::error::… isn't filled in yet"; exit 1` lines) with the real step. The `STACK:` comments may stay as documentation; `grep -n "isn't filled in yet" .github/workflows/*.yml` must come back empty.
4. **Pin actions to current releases.** Every `uses:` is pinned to a commit SHA, with the tag in a comment. `<kickoff repo>/scripts/action-pin.sh actions/checkout actions/upload-artifact actions/download-artifact <toolchain actions…>` prints `owner/repo@<sha> # <tag>` for each latest release. Update the pins and the reference.md row ("Pinned action versions").
5. **Wire the build type into the app:** the version and the channel come from the build, never from code. A dev build shows "<App> Dev X.Y.Z" (desktop apps also install side by side); a local build without values is dev `0.0.0`. How, per stack: stacks.md.
6. **Docs:** the stack rows in ci-guide.md (§1 table, §6 limit line, §7 "Merge" row), the commands in setup.md §4 and CLAUDE.md "Commands", architecture "Builds" and "CI".
7. **GitHub (each step needs the owner's go-ahead; it leaves the machine, D-003):**
   - `gh auth status` lists the `workflow` scope (otherwise `gh auth refresh -s workflow`).
   - Create the repo and push `main` (setup.md §3).
   - Apply the merge settings and read them back (setup.md §3).
   - Apply the ruleset on `main` and read it back (setup.md §3). It names the required checks `check` and `pr-title`, the job names in `ci.yml` and `pr.yml`.
   - Add the secrets the publish step needs (setup.md §3).
   - Push the branch; `ci.yml` must go green (`gh run watch`).
8. **First dev build.** The *Run workflow* button only appears once `release.yml` is on `main`, so M0's dev builds use hand-pushed tags: `git fetch origin --tags && tools/release/version.sh next-dev` (expect `0.0.1`), then `git tag v0.0.1 && git push origin v0.0.1` (go-ahead). Follow it with `gh run watch`, then check the result on the target platform. Repeat with `v0.0.2` for the upgrade check.
9. **Merge M0** (go-ahead): a PR titled `feat(m0): foundations`; it shows `check` and `pr-title` as required, and the `pr-title` check says "Merging this releases v0.1.0". After the squash merge, CI tags `v0.1.0` and publishes the release. Then run *Run workflow → test* once on `main` to show the button works, and record all of it in roadmap "▶ Now".

## Why the pieces are built this way
Each line guards against a real failure; keep them when adapting.
- **The tag is created last** (publish job): a failed run leaves no tag, and a re-run gets the same number.
- **`concurrency: release` without cancelling:** version numbers are one series, so runs must not overlap.
- **Tests run again in release.yml:** dev builds from a tag push or the button never pass through a PR, so the required checks don't cover them.
- **The PR-title check has its own workflow:** a job skipped by `if:` reports success, so `check` and `pr-title` in one workflow, each skipped on the other's event, could satisfy a required check without running it. Required job names stay unique and unskipped.
- **Ruleset on `main`:** on a public repo GitHub can enforce "PRs only, checks green" for free, so it's enforced instead of left to habit.
- **`shell: bash` workflow-wide:** GitHub's default shell has no `pipefail`, so `plan | tee` would hide failures.
- **PR text only through `env:`:** `${{ }}` inside `run:` would let a crafted PR title inject shell commands.
- **`persist-credentials: false`:** the checkout token isn't left in `.git/config` for later steps.
- **Pinned SHAs, minimal `permissions:`:** a moved tag or a compromised action can't change what runs.
- **Squash-only merges:** `version.sh` finds the current release through "tags reachable from main", which only works if branch commits (and their dev tags) never land on `main`.
