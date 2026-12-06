# Roadmap

Milestones, status, and backlog. The design is in [architecture.md](architecture.md), the reasons in [decisions.md](decisions.md).

---

## ▶ Now (handoff: update this at the end of every session)

Each milestone is worked from a clean start, so this section has to be enough to pick up the work cold.

- **Status ({{date}}): design done, M0 not started.**
  - Foundation docs and LICENSE ({{license}}) written. Local repo with one commit on `main`; nothing on GitHub yet.
  - {{Anything else true right now: accounts, devices, purchases, research still pending.}}
- **Next action (M0):**
  1. Create the GitHub repo and push `main` (setup.md §3).
  2. `git switch -c m0-foundations`, then work through the M0 list below from the top.
  3. Release kit: copy from `{{absolute kit path}}`, following `{{absolute path of release-kit.md}}`.
- **How work flows** (D-001, D-002, D-003): small Conventional Commits on the milestone branch; pushes, tags, PRs, merges, and workflow runs are deliberate steps; squash merge with a Conventional Commits PR title, which decides the release.
- **Blockers:** {{none | ...}}. {{Open questions the next milestone needs (Q-x).}}

---

## Milestone overview

<!-- kickoff: Where = "anywhere" or the place/device it depends on. Cost = money to spend in that milestone (hardware, services), "$0" if none. -->
| # | Milestone | Where | Cost | Status |
|---|---|---|---|---|
| M0 | Foundations: repo, skeleton, CI, release pipeline | anywhere | $0 | not started |
| M1 | {{The riskiest assumption, proven}} | {{...}} | {{...}} | not started |
| M{{n}} | MVP polish and **v1.0.0** | {{...}} | {{...}} | not started |

How each milestone is worked:
- **Its own branch** (`m0-foundations`, `m1-{{short-name}}`, ...). It collects many small commits, then gets **squash-merged** into `main` through a PR once "Done when" is checked, and the branch is deleted. The merge makes CI tag and publish the release (D-002). Version numbers are decided per merge and don't have to match milestone numbers.
- Work in small steps.
- Run `{{check command}}` before calling anything done.
- Tick the boxes here.
- Record new decisions in decisions.md and new facts in reference.md.
- **A milestone is done only when its "Done when" list is checked on the target platform.**

---

## M0: Foundations
**Goal:** A tag on the milestone branch produces a dev build that {{installs / opens / runs}} on {{the target}}, and merging the M0 PR releases `v0.1.0`. Everything later builds on this pipeline.

Branch `m0-foundations`.

- [ ] Create the public repo `{{owner}}/{{repo}}` and push `main` (its first commit holds the foundation docs and the LICENSE). Branch `m0-foundations`.
- [ ] Repo settings (D-001): squash merges only, squash title = PR title, squash message = PR description, delete branches after merge. Read them back (setup.md §3).
- [ ] Ruleset on `main` (D-001): PRs only, required checks `check` and `pr-title`, no force pushes or deletion (setup.md §3). Read it back.
- [ ] `README.md`: what it is, how to install or open it, how to build and run it, the license.
- [ ] {{Skeleton: the stack's project layout (architecture §4), one real test, and the app shows its name, version, and build type from build-time values.}}
- [ ] Build-type switch (D-002, architecture §{{Builds}}): {{how the version and dev/release get into a build}}. Local builds default to dev `0.0.0`.
- [ ] Release kit (D-002): `tools/release/` and `.github/workflows/` from `{{absolute kit path}}`, following `{{absolute path of release-kit.md}}`. Stack steps filled in, actions pinned to current SHAs. `tools/release/test.sh` and shellcheck pass.
- [ ] `ci.yml` green on the branch; the first PR shows `check` and `pr-title` as required checks.
- [ ] First dev build: tag `v0.0.1` pushed by hand on `m0-foundations` (the *Run workflow* button only exists once `release.yml` is on `main`) → {{GitHub pre-release with the build / preview deploy}}.
- [ ] Verify the outside facts M0 depends on (reference.md) and update their status.
- [ ] Document the commands (CLAUDE.md "Commands", setup.md §4) and the stack rows of ci-guide.md.
- [ ] PR `m0-foundations` → `main`, title `feat(m0): foundations`. The merge makes CI release `v0.1.0`.

**Done when** (on {{the target}}, with builds from CI):
- [ ] `v0.0.1` {{installs and starts / opens at the preview URL / installs with the package manager}} and shows "{{App name}} Dev 0.0.1".
- [ ] `v0.0.2` {{installs over it / replaces it}}.
- [ ] After the merge, CI publishes `v0.1.0` as a release, and it {{installs next to the dev build / is live in production / installs from the registry}}. *Run workflow → test* on `main` produces an artifact and publishes nothing.
- [ ] The M0 PR stayed blocked until `check` and `pr-title` passed, and `gh api repos/{{owner}}/{{repo}}/rules/branches/main` lists the ruleset's rules (`deletion`, `non_fast_forward`, `pull_request`, `required_status_checks`).

---

<!-- kickoff: One section per milestone up to the MVP. M1 proves the riskiest assumption from the reality check, as cheaply as possible. Every later milestone ends with something usable. Format: Goal; branch; tasks as checkboxes (concrete deliverables, tests included; mark work that needs a place, a device, or a purchase, and put purchases after the work that proves they're needed); "PR → main" as the last task; then "Done when": checks a person performs on the target platform ("X happens when I do Y"), not "code written". -->
## M1: {{Name}}
**Goal:** {{...}}

Branch `m1-{{short-name}}`.

- [ ] {{...}}
- [ ] PR → `main`; the merge releases the next version (D-002).

**Done when:**
- [ ] {{...}}

---

## M{{n}}: MVP polish and v1.0.0
- [ ] {{Settings, error and empty states, logging, update prompt, whatever the MVP still lacks.}}
- [ ] Answer the open questions the MVP needs, and record the decisions.
- [ ] Merge with `Release: major` in the PR description → **`v1.0.0`** (or later, if more goes into the MVP; D-002).

**Done when:**
- [ ] {{An end-to-end session on the release build, on the target, the way it will really be used.}}

---

## After the MVP
- {{Later milestones: platforms, big features, each with the decision to make first.}}

---

## Backlog (deferred; don't lose these)
- {{Every idea from the design discussion that isn't in a milestone, with its reason or trigger.}}

---

## Completed
| Milestone | Date | Tag | Notes |
|---|---|---|---|
| Design + foundation docs | {{date}} | — | architecture, decisions, reference, roadmap, setup, ci-guide; LICENSE ({{license}}) |
