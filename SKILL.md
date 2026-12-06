---
name: kickoff
description: Plan and set up a new software project (web app, desktop app, CLI tool or library) from an idea. Runs a design interview with a go/no-go reality check, then writes the project's docs system (CLAUDE.md, roadmap with milestones and backlog, architecture, decisions log, reference facts, setup, CI guide) and, in M0, installs a ready-made release kit (Conventional Commits, squash merges, vX.Y.Z versions picked by CI, GitHub Actions CI and release workflows). Use whenever the user wants to start, plan, scope, or bootstrap a new project or app idea, write an MVP plan or roadmap for something not built yet, or set up this docs/versioning/CI structure in a new or very young repo, even if they don't say "kickoff". Also use when a project's roadmap says to install the release kit.
argument-hint: "[app idea] | kit"
---

# Kickoff

Turns an idea into a planned project that a fresh session can pick up cold: a design interview with a go/no-go check, the docs system, and (in M0) the release kit. It reproduces a setup that worked: docs that hand off between sessions, decisions with reasons, facts with a checked/unchecked status, one branch and one squash commit per milestone, and version numbers that CI picks.

Two entry points:
- **`/kickoff [idea]`**: a new project. Phases 1–5 below. Ends with a local repo holding the docs, ready for M0.
- **`/kickoff kit`**, or a roadmap item pointing at the kit: install the versioning and CI kit into an existing project during M0. Read [references/release-kit.md](references/release-kit.md) and follow it; the rest of this file doesn't apply.

For an existing repo without these docs: run the same phases, but take answers from the code where it already decides them, and keep what's there.

## How to run the conversation
The owner wants a partner, not a form. The design discussion is the most valuable part of a kickoff, so:
- Read [profile.md](profile.md) first: the owner's standing preferences and environment. Don't ask what it answers; confirm the parts that might not fit this project.
- Detect instead of asking: `gh api user --jq .login`, `git config user.name`, `uname -r` (WSL?), which tools are installed (`command -v gh jq shellcheck …`).
- Ask 2–4 questions at a time: prose for open questions, AskUserQuestion for real choices (recommended option first, with the reason).
- Push back when something looks wrong: an unrealistic goal, an unneeded platform, an expensive dependency, a legal problem. Say why, then let the owner decide.
- Research outside facts as they come up (API terms and limits, prices, platform rules, what already exists) and say how sure you are. Use real samples and numbers: "about 5 of 14" beats "some".

## Phase 1: Understand the goal
Work through [references/interview.md](references/interview.md) §1–§3 conversationally. You need, in the owner's words:
- the goal: what they'll be able to do that they can't today, and what the first real use looks like;
- who uses it and where (platforms, devices, places);
- where its data or content comes from, and whether that source is allowed and dependable;
- constraints: money (one-time and monthly), legal and privacy limits, time, and what they want to learn;
- what already exists that does this, including doing nothing.

## Phase 2: Reality check (the gate)
Before any design, write up the check from [references/interview.md](references/interview.md) §4: the promise the MVP can keep, the gap against the owner's goal, what's already possible today without building anything, the riskiest assumption with its cheapest test, and the cost. Then ask plainly: **build**, **reshape** (change goal or scope, then check again), or **stop**, with your recommendation.

Why this gate exists: a project can document its limits accurately and still get built for weeks before anyone notices that those limits rule out the goal the owner actually had. Typical cases: the goal is "every X, for free" and the only legal free source covers a third of the Xs; or a device or app the owner already has does what the project would. Each limit looks reasonable on its own in the design docs, and the problem only shows when the promise is held against the goal in the owner's own words. Doing that before building catches it on day one. Stopping here is a good outcome; say so if that's where the check points.

## Phase 3: Shape the project
Settle these with the owner, giving a recommendation each time:
1. Platforms and their order, and the stack, with rejected alternatives and why.
2. The kind of project (web app, desktop app, CLI tool or library). Read the matching part of [references/stacks.md](references/stacks.md): what dev builds and releases mean, where they go, and what M0 involves.
3. Repo name (repos are public: profile), the license (no default: explain the main options in a sentence each, check that key dependencies allow it, recommend one; it becomes a decision), and the app name (a placeholder is fine; it's set in one place).
4. Milestones: M0 Foundations (standard), M1 proves the riskiest assumption, every later milestone ends with something usable, the MVP ends with `v1.0.0`. Roughly 3–6 milestones up to the MVP, each with "Done when" checks a person performs on the target platform. Mark spending and place-dependent steps.
5. Backlog: everything mentioned that isn't in a milestone.
6. Open questions (with the milestone that needs each answer) and risks (with mitigations).

Show the milestone list and the main decisions in a short summary, and get an OK before writing files.

## Phase 4: Write the docs
1. Agree on the project folder (default `~/<repo-name>`). Never write into a folder with unrelated content.
2. Copy the templates: [templates/CLAUDE.template.md](templates/CLAUDE.template.md) → `CLAUDE.md`, [templates/docs/](templates/docs/) → `docs/`. Copy the dotfiles from [kit/dotfiles/](kit/dotfiles/) as `.gitignore`, `.gitattributes`, `.editorconfig`, and add the stack's ignore lines. Write `LICENSE` from GitHub's license texts (`gh api licenses/<key> --jq .body`, keys from `gh api licenses --jq '.[].key'`) and fill in a bracketed year and copyright holder if the text has them (holder: `git config user.name` unless the owner wants another name; it will be public).
3. Read [references/docs-system.md](references/docs-system.md), then fill every `{{…}}` and follow, then delete, every `<!-- kickoff: … -->` note. The essentials:
   - Docs describe the project, not the people or tools building it (no assistant, no "the owner decided"). Give reasons instead of who said what. CLAUDE.md is the one exception: it's the working agreement.
   - Absolute dates. Outside facts go into reference.md with a status (official / observed / community / unverified) and a date.
   - Every project decision has a "Why". The reality check's gap goes into architecture §1 and a decision.
   - Keep D-001–D-005 as they are unless the project needs a different rule; then rewrite the entry and say why.
4. Write "▶ Now" so a fresh session can start M0 cold. The M0 "Release kit" item names the kit's absolute path (`readlink -f` of this skill's `kit/` folder) and its instructions (`references/release-kit.md` next to it).
5. Check: `grep -rnE '\{\{|kickoff:' CLAUDE.md docs/` returns nothing, and the links between the docs resolve.

## Phase 5: First commit and handoff
1. `git init -b main`, then commit the docs, LICENSE, and dotfiles as `docs: add project foundation docs`. This first commit is the only one made straight on `main`. Commit without asking (D-003) and say what was committed.
2. Don't create the GitHub repo, push, or change settings here. Those are M0 steps, and each needs the owner's go-ahead. The repo will be public from its first push, so nothing in this commit may be secret or personal beyond the LICENSE's copyright line.
3. Tell the owner briefly: where the project is, the promise and gap they accepted, the milestone list, and how to start M0 (open the folder, start a fresh session, ask to start M0; that session reads CLAUDE.md and "▶ Now").

## Improving this skill
When the owner corrects the process in a way that should hold for every future project (a new standard rule, a better template section, a kit fix), offer to update this skill too: edit the files in its repo (`readlink -f` of this folder), run `kit/tools/release/test.sh` if the kit changed, and commit there. Lessons that only concern one project stay in that project.
