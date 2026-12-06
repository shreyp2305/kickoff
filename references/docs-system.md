# The docs system

Six documents plus CLAUDE.md. Each has one job. Together they let a fresh session, or the owner alone, pick up the work cold. Read this before writing them.

## What goes where
| Document | Holds | Changes when |
|---|---|---|
| `CLAUDE.md` | The working agreement for the assistant: session start/end routine, rules that don't bend, environment, stack, commands. **The only file that may talk about the assistant and the owner.** | Rules or commands change |
| `docs/roadmap.md` | **▶ Now** (the handoff: status, next action, blockers), the milestone overview, one section per milestone with checkboxes and "Done when", after-MVP plans, the backlog, the completed table | Every session |
| `docs/architecture.md` | What is built and how the parts fit: goal and scope (including what the MVP won't do), principles, system overview, stack, repo layout, domain model, project sections, configuration, builds and CI, security, testing, open questions (Q-x) and risks (R-x), glossary | The design changes (always together with a decision) |
| `docs/decisions.md` | Why: numbered decisions with status, reason, and rejected alternatives | A decision is made or changed |
| `docs/reference.md` | Facts about outside systems (APIs, devices, platforms, vendors, GitHub), each with a status and a date, plus sources | A fact is found, confirmed, or disproved |
| `docs/setup.md` | Environment snapshot, one-time setup, GitHub setup, development loops and commands, secrets table, checklists | The environment or commands change |
| `docs/ci-guide.md` | How versions and tags are chosen and what each action does (merge, tag push, *Run workflow*) | `ci.yml`, `pr.yml`, `release.yml`, or `version.sh` change |

Say each thing once, in its home, and link to it from elsewhere: "(D-012)", "architecture §7", "reference §2". Refer by name to sections whose number may shift: architecture, section "Configuration".

## Identifiers
- **D-xxx**: decisions, three digits, never reused (a gap is a removed decision). D-001–D-005 are the standard working rules from the template; project decisions start at D-006.
- **Q-x**: open questions, each with the milestone that needs the answer. When answered, the answer becomes a decision and the question is deleted.
- **R-x**: risks, each with a mitigation.
- **M0, M1, …**: milestones. Branch names `m<N>-<short-name>`.

## Statuses
**Decisions:** **Accepted** (settled; reopened only with new information) or **Proposed** (says when it gets decided). A changed decision is rewritten in place or replaced; superseded text is deleted, not struck through. Git keeps the history.

**Facts** in reference.md:
- **official**: the vendor's own documentation (name the page, and its date if it shows one)
- **observed**: seen directly (request made, device tested), with the date and how
- **community**: forums, third-party projects. Verify before relying on it.
- **unverified**: general knowledge. Name the milestone that verifies it.

Conclusions drawn from facts are labeled "inference", with what they follow from.

## Writing rules
- **Objective.** Everything except CLAUDE.md describes the project, not who builds it: no mention of an AI assistant or of the owner/developer ("the owner wants", "checked by …"), and no permission wording ("after a go-ahead", "without asking"). Give the reason for a decision, not who made it. The owner is learning to run projects alone, so the docs must make sense on their own.
- **Absolute dates** (2026-12-06), never "today" or "last week".
- **Reasons over rules.** Every decision has a Why. Rules in CLAUDE.md point at their decision.
- Short sentences. Bold the fact a reader must not miss. Tables for lists of facts. Plain words over jargon; define unavoidable terms in the glossary.
- Prices, limits, and versions carry a date and a status.
- **Nothing secret or identifying** (D-005): no IPs, device IDs, serials, tokens, addresses, real names, or emails in docs, fixtures, or examples. Use placeholders (`<ip>`, `<device-id>`, `<name>`).

## ▶ Now
The handoff between sessions. A fresh session reads it first and must be able to act without any other memory. It always has:
- **Status (date): the milestone state in one line**, then sub-bullets for what's true right now (versions released, what's installed where, half-done work).
- **Next action:** numbered, concrete steps, with exact commands where they help (branch names, workflow runs).
- **How work flows:** one line pointing at D-001–D-003.
- **Blockers:** or "none", plus the open questions the next milestone needs.
- Optional **Notes carried over:** surprises from the last milestone that the next one needs to know.

## Milestones
- **M0 Foundations** is the same every time (template). **M1 proves the riskiest assumption** from the reality check. Every later milestone ends with something usable. The last MVP milestone is polish and `v1.0.0` (through `Release: major`). Roughly 3–6 milestones up to the MVP.
- Each milestone: **Goal**, branch, tasks as checkboxes (concrete deliverables, tests included), "PR → `main`" last, then **Done when**: checks a person performs on the target platform, usually with the build CI produced. Not "code written", but "X happens when I do Y".
- The overview table marks cost and location. Purchases come after the work that proves they're needed.
- Ticked boxes get the date and how they were checked: "**Checked 2026-12-06:** …".
- A finished milestone moves to the Completed table with its date and release tag.

## Backlog
Every idea that came up and isn't in a milestone, with its reason or trigger. Nothing lives only in a conversation.
