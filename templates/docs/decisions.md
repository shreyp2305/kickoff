# Decisions

Why the project looks the way it does. Only decisions that are in effect are listed. **Accepted** decisions are settled; reopen one only with **new information**. When a decision changes, its entry is rewritten (or replaced by a new one) and anything that no longer applies is removed; earlier versions stay in the git history. Numbers are never reused, so a gap is a removed decision.
Statuses: **Accepted** (in effect) · **Proposed** (under consideration).

D-001 to D-005 are the standard working rules: git, versions, commits, CI cost, repo hygiene. Project decisions start at D-006.
Unless noted, everything here was decided in the design discussion of {{date}}.

<!-- kickoff: Entry format; use only the fields that carry information.
### D-0xx: Short title. **Accepted** (or **Proposed**, saying when it gets decided)
- **Decision:** what was chosen.
- **Why:** the reason, in terms of the goal and constraints. A decision without a "Why" isn't finished.
- **Rejected:** alternatives, each with its reason.
- **Risk:** what could go wrong (link R-x).
- **Revisit if:** the new information that would reopen it.
- **Implication:** what follows elsewhere.
Short entries. Dates in later entries: "**Accepted** (2026-12-05)". -->

---

### D-001: Git workflow. **Accepted**
- **Branches:** each milestone gets its own branch (`m0-foundations`, `m1-…`), merged into `main` through a **pull request** with CI green, once its "Done when" list is checked.
- **History:**
  - Small, focused commits with [Conventional Commits](https://www.conventionalcommits.org/) messages (`feat:`, `fix:`, `docs:`, `test:`, `build:`, `ci:`, `refactor:`, `chore:`).
  - **Squash merge:** a milestone branch collects many small commits while the work is in progress, and the merge into `main` squashes them into **one commit per milestone**. The individual commits stay visible on the PR page on GitHub.
  - The PR title becomes that commit's message, so it follows Conventional Commits, e.g. `feat(m1): {{…}} (#N)`. It decides the release (D-002).
  - After the merge, the milestone branch is deleted (a squashed branch can't be reused), and the next milestone branches from the updated `main`. Dev tags on deleted branch commits still work, because the tags keep those commits reachable.
- **Enforced by repo settings** (setup.md §3): only squash merges; the squash commit's title is the PR title and its message the PR description; branches deleted after a merge.
- **Enforced by a ruleset on `main`** (setup.md §3): changes only through pull requests; the status checks `check` (tests, `ci.yml`) and `pr-title` (`pr.yml`) must pass before a merge; no force pushes, no deletion. The ruleset applies to admins too. `release.yml` still re-runs the tests before it publishes, because dev builds from a tag push or the *Run workflow* button never pass through a PR.
- **Why:** one readable commit per milestone on `main`, releases decided by the PR title, and a history that still makes sense later.

### D-002: Versioning and release automation. **Accepted**
**Rules:**
- **One format:** every version is `X.Y.Z`, every tag `vX.Y.Z`. No suffixes.
- **Where the tag sits decides the build type:**
  - On a milestone-branch commit → **dev build**, published as a GitHub **pre-release**. {{What a dev build is here, e.g. "{{App name}} Dev", which installs side by side with the release / a preview deploy / a pre-release download only.}}
  - On a `main` commit → **release build**, a normal GitHub release. {{What a release is here, e.g. the installer / the production deploy / the registry package.}}
- **CI creates the release tag** when a PR merges into `main`. Nobody tags `main` by hand.
- **One shared patch series per `X.Y`:** every new tag, on a branch or on `main`, takes the next free patch number. Git refuses duplicate tags.
- **Versions aren't tied to milestones.** The bump is decided per merge, so `v1.0.0` comes from a deliberate `Release: major`, not automatically at the end of the MVP.
- The version shown in the app is the tag without the `v`. {{Platform limits, e.g. MSI: at most 255.255.65535, enforced through `VERSION_MAX` in version.sh.}}

**Mechanics:**
- **Bump rule**, read from the squash commit on `main` (title = PR title, body = PR description, D-001):
  - `feat` → minor · `fix`, `perf` → patch · `docs`, `chore`, `ci`, `build`, `test`, `refactor`, `style`, `revert` → **no release**.
  - A line `Release: major|minor|patch|none` in the PR description overrides it. **Major only through that line** (a `!` in the title doesn't count, because breaking changes are normal before 1.0).
- **Numbers**, computed by one script `tools/release/version.sh` that CI and people both use:
  - current release = the highest `vX.Y.Z` tag reachable from `main` (`0.0.0` if none). This relies on **squash-only merges**: branch commits never land on `main`.
  - next release: major `(X+1).0.0`, minor `X.(Y+1).0`, patch `X.Y.(highest patch of any tag in X.Y + 1)`.
  - next dev build: `X.Y.(highest patch of any tag in X.Y + 1)`.
- **Dev builds, two ways:**
  - **Run workflow → dev build:** the button on `release.yml` (or `gh workflow run release.yml --ref <branch> -f kind=dev`). CI picks the number, tests, builds, tags the branch's latest commit, and publishes. Refused on `main`. Works only once `release.yml` is on `main` (reference.md, GitHub), so it becomes **the usual way from M1**.
  - **Tag push** (M0, and the backup afterwards): the tag is pushed by hand on the milestone branch, numbered by `version.sh next-dev`. CI rejects a dev tag that isn't the next free number or that sits on a `main` commit.
- **Run workflow → test build:** the same button with `kind=test`: a build of either type as a short-lived artifact. No tag, no number used, nothing published.
- **Safety:** the tag is created only after the build and the tests passed, so a failed run leaves no tag behind. Re-running a failed run reuses the same number.
- **Catch-up:** the bump is the strongest among **all** of main's commits since the last release tag, normally just the newest merge. If a release run fails or is cancelled and another PR merges, the next run releases both. A commit on `main` with an invalid title counts as `none` with a warning instead of blocking every later release.
- **Never backwards:** a re-run never re-publishes an older dev tag once a newer one exists.
- **PR check:** validates the PR title and any `Release:` line, and shows "merging this releases vX.Y.Z".
- **Example:** M0 dev builds `v0.0.1`, `v0.0.2` → merge `feat(m0): …` → `v0.1.0`. M1 dev `v0.1.1`… → merge → `v0.2.0`. A hotfix `fix: …` while M2 is at `v0.2.3` → `v0.2.4`, and M2 continues at `v0.2.5`.
- Details, and what to expect from each action: [ci-guide.md](ci-guide.md).
- **Why:** nobody does version math by hand, every build is traceable to a commit, dev builds can't be mistaken for releases, and a release is always a deliberate merge.

### D-003: Commit freely; anything that leaves the machine is deliberate. **Accepted**
- **Freely:** local commits on the milestone branch (small, Conventional Commits), as the work goes.
- **Deliberate, reviewed each time:** anything that leaves the machine or publishes something: `git push`, tags, PRs, merges, starting a workflow (`gh workflow run`), GitHub settings, deploy keys and secrets.
- **Why:** commits are local and easy to undo (amend, reset) until they're pushed, so treating each one as a checkpoint only slows the work down. The push is the review point.
- **Still never:** commits straight to `main` (apart from the repo's very first commit), or rewriting history that is already pushed.

### D-004: CI runs: fast checks always, builds on demand. **Accepted**
- A **Linux** job runs the tests on **every push (any branch) and every pull request**. It's the fastest runner and catches breakage early.
- Packaging (often on slower Windows or macOS runners) runs only for dev builds, merges into `main`, and manual runs.
- Standard runners cost nothing on a public repo (reference.md, GitHub). If the repo ever goes private, Actions minutes become limited and this split also keeps costs down.
- Workflow artifacts are kept 1–3 days: they're temporary by design, and release files live in GitHub Releases.

### D-005: Repo hygiene and privacy. **Accepted**
- **The repo is public:** code, history, issues, pull requests, Actions logs, and releases are visible to anyone, and pushed history is effectively permanent. Never commit secrets, tokens, keys, `.env` files, logs, or anything personal or identifying: {{project examples: names, emails, addresses, IPs, device IDs and serials, account IDs}}. Recorded responses from real services or devices are **sanitized** before commit.
- **Untrusted input in CI:** PR titles, descriptions, and code from forks are untrusted. PR workflows use the `pull_request` event (read-only token, no secrets for forks), never `pull_request_target`; PR text reaches scripts only through `env:`. Secrets are used only by `release.yml`, which runs on pushes to `main`, tags, and manual runs.
- Build-time config holds non-sensitive values only, because anything inside a build can be extracted (architecture, "Configuration").
- No telemetry or analytics unless a decision adds them. Outbound requests use a generic User-Agent `{{AppId}}/<version>` and never carry personal information.

<!-- kickoff: Project decisions from here, starting at D-006: the license (and any dependency licenses that constrain it), platforms and their order, the stack (with rejected alternatives), data sources and their limits, the scope accepted at the reality check (the gap), distribution and updates, and everything else the interview settled. -->
