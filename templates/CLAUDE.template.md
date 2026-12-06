# CLAUDE.md: {{App name}}

<!-- kickoff: One paragraph, key words in bold: what it does for whom ("Open it, …"), the platforms in order, where its data or content comes from, and what it deliberately won't do (the gap from the reality check). A fresh session must understand the project from this paragraph alone. -->
{{Summary paragraph}}

## Start of every session
1. Read **[docs/roadmap.md](docs/roadmap.md) → "▶ Now"** for status, the next action, and blockers. Work on the current milestone only. Each milestone is worked in a **fresh session**, so "▶ Now" is the handoff: don't rely on memory of earlier sessions.
2. Read only what the task needs:
   - [docs/architecture.md](docs/architecture.md): the design. §{{N}} lists open questions (Q-x) and risks (R-x).
   - [docs/decisions.md](docs/decisions.md): why things are the way they are. **Accepted decisions are settled.** Reopen one only with new information. A changed decision is rewritten or replaced, and superseded entries are deleted (git history keeps them).
   - [docs/reference.md](docs/reference.md): facts about {{the outside systems: APIs, services, devices, platforms}} and GitHub, each with a status. **Anything marked community or unverified must be checked before you rely on it.**
   - [docs/setup.md](docs/setup.md): environment, tools, secrets, development loops{{, checklists}}.
   - [docs/ci-guide.md](docs/ci-guide.md): how versions and tags are chosen (`version.sh`) and what each action does. **Update it whenever `ci.yml`, `pr.yml`, `release.yml`, or `version.sh` change.**
3. Once the repo exists: `git status` and `git log --oneline -10`.

## End of every session, or whenever a task is done
- Update **roadmap "▶ Now"** (what changed, the next action, blockers) and tick the checkboxes. Write it so the next session can start cold.
- If a decision was made or changed: add a **decisions.md** entry and update architecture.md in the same change.
- If you confirmed or disproved an outside fact: update **reference.md** with the date and how you checked.
- Ideas for later go in the roadmap **Backlog**, never only in chat.

## Rules that don't bend
<!-- kickoff: Project-specific rules first, each pointing at its decision: legal or ethical limits, platform limits, privacy specifics, the scope promise. Then the standard rules below; change one only through a decision. Environment rules from the owner profile go last (for example "No development tools on Windows" when the targets include Windows). -->
- {{Project rule}} (D-0xx).
- **Nothing secret or identifying** in the repo, fixtures, build config, builds, or logs you commit: {{project examples: tokens, keys, IPs, device IDs, names, emails, addresses}}. The repo is public (D-005).
- **No telemetry.** The User-Agent is `{{AppId}}/<version>`, and personal information never goes into outbound requests (D-005).
- **Build only the current milestone**, and keep the extension points: {{interfaces from architecture}}.
- **Ask and push back.** The owner explicitly wants this. If a request conflicts with the docs or looks like a bad direction, say so with reasons before acting. When something is ambiguous, ask instead of guessing.
- A milestone is **done only when its "Done when" list is checked on the target platform**, usually {{with the build CI produced: installed / deployed / run on the target}}. Say plainly what was and wasn't checked.
- **Git (D-001, D-002, D-003):**
  - One branch per milestone (`m0-foundations`, ...), with many small commits while working. Merged into `main` through a PR with CI green (a ruleset enforces it) as a **squash merge**: one commit per milestone, with the PR title in Conventional Commits form. Delete the branch afterwards. Never commit straight to `main`.
  - Versions and tags follow **D-002**: one format `vX.Y.Z`. A tag on a milestone branch makes a dev build (pre-release); CI creates the release tag on `main` when a PR merges. Never tag `main` by hand. Patch numbers are one shared series, so take the next free one (`tools/release/version.sh`). From M1, dev builds normally come from *Run workflow → dev build*, where CI picks the number.
  - Small commits with Conventional Commits messages.
  - **Commit locally without asking** (D-003), and say what you committed. **Push, tag, open PRs, merge, start workflows, or change GitHub settings/keys/secrets only after the owner's explicit go-ahead, every time.**
- **Docs stay objective.** Everything in the repo except this file (docs, code comments, commit messages, PR titles and descriptions, release notes) describes the project, not the people or tools building it: no mention of an AI assistant, of the owner/developer ("the owner wants", "owner's choice", "checked by the owner"), or of who decided or typed what, and no permission wording such as "after a go-ahead" or "without asking". Give the reason for a decision, not who made it. The working agreement with the assistant lives only here. The owner is learning to run the project without help, so the docs must work on their own.
- {{Environment rule from the owner profile, if it applies}}

## Environment (details in setup.md)
- {{Where development runs, e.g. WSL2 (Ubuntu 24.04) on the Windows 11 dev laptop; what that means for testing on the target}}.
- {{Tools verified installed, with the date}}.
- GitHub owner: `{{owner}}`. Code repo: `{{owner}}/{{repo}}` (public, {{license}}).

## Stack
{{One line: languages, frameworks, key libraries, build tool, CI (GitHub Actions: Linux tests on every push; builds for dev builds, merges, and Run workflow).}}

## Commands
<!-- kickoff: The real commands arrive in M0. Until then keep the version.sh lines and one line saying the build commands are defined in M0. -->
- {{Build/test/run commands (defined in M0)}}
- `tools/release/version.sh current|next-dev|next-release BUMP|pending-bump` (D-002 numbers; `git fetch origin --tags` first). `printf 'feat: x' | tools/release/version.sh bump-of` checks a title. `tools/release/test.sh` tests the release scripts (CI runs it, plus shellcheck).
