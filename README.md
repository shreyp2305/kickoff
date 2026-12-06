# kickoff

A Claude Code skill that starts new software projects the same way every time: a design interview with a go/no-go reality check, a docs system that hands work from one session to the next, and a release kit (Conventional Commits, squash merges, `vX.Y.Z` versions picked by CI, GitHub Actions CI and release workflows). Extracted from the Home TV project, where this setup was built and tested.

## Use
- **New project:** in Claude Code, run `/kickoff <one-line idea>` (or just describe a new project). Interview → reality check → milestone plan → docs → first local commit. Nothing is pushed.
- **M0 of that project:** the roadmap points at `kit/` and `references/release-kit.md`; `/kickoff kit` does the same.

## Install (once per machine)
```bash
git clone <this repo> ~/kickoff
mkdir -p ~/.claude/skills && ln -s ~/kickoff ~/.claude/skills/kickoff
```
Update with `git -C ~/kickoff pull`. The link means edits in `~/kickoff` are live immediately.

## Layout
| Path | What |
|---|---|
| `SKILL.md` | The workflow Claude follows (phases 1–5, kit mode) |
| `profile.md` | The owner's standing preferences and environment (the only personal file) |
| `references/interview.md` | Interview questions and the reality check |
| `references/docs-system.md` | What each doc is for, identifiers, statuses, writing rules |
| `references/stacks.md` | Web app, desktop app, CLI/library recipes for the kit's stack steps |
| `references/release-kit.md` | Installing the kit in M0, and why it's built the way it is |
| `templates/` | `CLAUDE.template.md` and `docs/*.md`, with `{{…}}` slots and `<!-- kickoff: … -->` notes |
| `kit/` | Files copied into projects: `tools/release/*.sh`, `.github/workflows/*.yml`, `dotfiles/` |
| `scripts/action-pin.sh` | Prints current SHA pins for GitHub Actions |

## Changing it
- Keep templates and kit generic: nothing that belongs to one project.
- After changing anything in `kit/tools/release/`: `kit/tools/release/test.sh` and `shellcheck --severity=warning kit/tools/release/*.sh scripts/*.sh` (CI runs both).
- `templates/docs/ci-guide.md` describes `version.sh` and the workflows: change them together.
- `CLAUDE.md` in a project would be loaded as instructions, so the template is named `CLAUDE.template.md`; the dotfiles live in `kit/dotfiles/` without their dot so they don't apply to this repo.
