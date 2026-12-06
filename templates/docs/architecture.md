# {{App name}}: Architecture

> **What** we're building and **how** the parts fit together.
> Why each choice was made: [decisions.md](decisions.md) · facts about outside systems: [reference.md](reference.md) · plan and status: [roadmap.md](roadmap.md) · environment and commands: [setup.md](setup.md) · versions and CI: [ci-guide.md](ci-guide.md)
> Last full revision: {{date}}. `D-xxx` = decision, `Q-x` = open question, `R-x` = risk (§{{N}}).

---

## 1. Goal and scope

**Goal:** {{The goal, in the terms of the people who'll use it: what they can do, where, when.}}

**Users:** {{Who, how many, how technical. Accounts or not.}}

**License:** {{license}} (D-0xx). The repo is public (D-005).

**MVP = milestones M0–M{{n}} on {{platform}}:**
- {{Capability}} (D-0xx).

**What the MVP won't do, and why:**
<!-- kickoff: The gap from the reality check, measured against the goal as originally stated, with the reason for each item (legal, cost, technical, data not available) and numbers where there are any. This is the scope accepted at kickoff; if it changes, the plan changes with a decision. -->
- {{...}}

**Not in the MVP** (roadmap backlog): {{...}}

### Principles
<!-- kickoff: Keep the generic ones that apply, add the project's own, each with its decision. -->
1. {{Project principle}} (D-0xx).
2. **Prove the riskiest part first, and spend as little as possible.**
3. **Design for what comes next, build only the current milestone.** The extension points are {{...}}.
4. **Nothing secret or personal goes into builds, the repo, or outbound requests** (D-005).
5. **Fail gracefully.** {{What that means here: a missing source, device, or network still leaves a working app that explains the problem.}}

---

## 2. System overview
<!-- kickoff: A plain-text diagram of the parts and the data flow, then one line per part. -->
```
{{diagram}}
```

---

## 3. Tech stack (D-0xx)
| Part | Choice | Why |
|---|---|---|
| {{...}} | {{...}} | {{...}} |

---

## 4. Repository layout (planned; created in M0)
```
{{repo}}/
├── CLAUDE.md
├── docs/                      # architecture, decisions, reference, roadmap, setup, ci-guide
├── tools/release/             # version.sh, test.sh (D-002)
├── .github/workflows/         # ci.yml, pr.yml, release.yml
└── {{source folders}}
```

---

## 5. Domain model (illustrative, not final code)
```
{{core types}}
```

---

<!-- kickoff: Project-specific sections go here: the core logic, each integration (link reference.md), the user experience per screen or command. Short, with decisions and facts linked. Renumber the sections after this one. -->

## 6. Configuration
- **Build-time config** is baked into builds and holds **non-sensitive values only**, because anything inside a build can be extracted.
- **Runtime config:** {{where the app keeps user settings and secrets: OS secure storage, environment variables, a settings file in the user's data folder}}. Runtime config overrides build-time config.
- {{Anything that identifies the user or their location is runtime config only, never in the repo (D-005).}}

---

## 7. Build, release, and updates

### 7.1 Builds (D-002)
| | Dev | Release |
|---|---|---|
| Tag | `vX.Y.Z` on a **milestone-branch** commit (created by CI from *Run workflow → dev build*, or pushed by hand) | `vX.Y.Z` on a **`main`** commit (created by CI when a PR merges) |
| GitHub | pre-release | release |
| {{What it is}} | {{e.g. "{{App name}} Dev", installs side by side / preview URL / pre-release download}} | {{e.g. "{{App name}}" / production / registry package}} |
| Version shown | `X.Y.Z` (dev) | `X.Y.Z` |

{{How the build type and version get into a build (e.g. Gradle properties, environment variables at build time). Local builds default to dev `0.0.0`.}}

### 7.2 CI (GitHub Actions)
How versions are chosen and what to expect from each action: [ci-guide.md](ci-guide.md).
- **`ci.yml`** (D-004): `ubuntu-latest`, on every push (any branch) and every PR: `{{check command}}`, shellcheck, and the release-script tests. Job `check`, required by the ruleset on `main` (D-001).
- **`pr.yml`** (D-002): on every PR event, the PR-title check, which shows what merging would release. Job `pr-title`, also required.
- **`release.yml`** (D-002):
  1. **plan** (Linux): from the trigger, work out the version, build type, and whether to publish (`tools/release/version.sh plan`); run the tests again.
  2. **package** ({{runner}}): build with the version baked in, self-test the result the way a user gets it ({{how}}), SHA-256 checksums. Artifact kept 1 day (3 for test builds).
  3. **publish** (Linux, not for test builds): create the tag if CI owns it, the GitHub release (pre-release for dev builds), then {{deploy / registry publish, or nothing}}. A re-run finishes a half-done publish instead of failing.
- Hygiene: third-party actions pinned to commit SHAs, minimal `permissions:`, untrusted PR text only through `env:`.
- Secrets: {{none | list, with the milestone that adds each}}.

### 7.3 Updates
{{How users learn about and get a new version: reload the page, the package manager, or an update prompt that asks GitHub's releases API (reference.md, GitHub).}}

---

## 8. Security and privacy
- **No secrets in builds or the repo** (D-005). {{Where real secrets live.}}
- **Outbound requests:** {{list of hosts the app talks to}}. All use the User-Agent `{{AppId}}/<version>` and carry no personal data. **No telemetry** (D-005).
- **Logs** stay on the device and are never committed.
- {{Project specifics: authentication, local network exposure, sanitizing recorded responses.}}

---

## 9. Testing
- **Unit tests:** {{what, against which recorded fixtures (`fixtures/<source>/<date>/`), with a fake clock where time matters}}.
- **Fakes:** {{fake services or devices used away from the real ones}}.
- **Self-test of the packaged build** in `release.yml` (see "CI" above).
- **Manual checklists** per milestone ("Done when", roadmap) {{and in setup.md}}.

---

## {{N}}. Open questions and risks

**Open questions** (answered ones are removed; the answers are in decisions.md)
| # | Question | Needed by |
|---|---|---|
| Q-1 | {{...}} | {{M?}} |

**Risks**
| # | Risk | Mitigation |
|---|---|---|
| R-1 | {{The riskiest assumption from the reality check}} | {{Proven first, in M1}} |

---

## {{N+1}}. Glossary
- {{Term:}} {{plain-language definition}}.
