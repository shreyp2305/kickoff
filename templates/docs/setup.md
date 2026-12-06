# Setup: environment, accounts, checklists

Everything needed to work on {{App name}} that isn't code. Steps marked **(interactive)** need someone at the keyboard: they prompt, need `sudo`, or need a browser login.

---

## 1. Environment snapshot (checked {{date}})

| | |
|---|---|
| Dev machine | {{OS, CPU/RAM if it matters}} |
| Development runs in | {{e.g. WSL2, Ubuntu 24.04, inside VS Code; WSLg for GUI apps}} |
| Installed (verified {{date}}) | {{git (identity configured), gh (logged in; scopes), jq, shellcheck, the stack's toolchain and versions}} |
| Target | {{where the app runs and how it gets there}} |
| {{Networking, devices, accounts}} | {{...}} |

Update this table when the environment changes.

---

## 2. One-time setup **(interactive: needs sudo)**

```bash
{{install commands for the stack}}
```

**Check it:**
```bash
{{version checks}}
gh auth status   # logged in, scopes include repo + workflow
```

---

## 3. GitHub **(interactive)**

1. **Log in from WSL:** `gh auth login -s workflow`. Choose GitHub.com, HTTPS, **Yes** to "Authenticate Git with your GitHub credentials", and log in with a web browser.
   - `-s workflow` adds the scope that **pushing `.github/workflows/` files needs**. Already logged in without it: `gh auth refresh -s workflow`.
   - WSL usually can't open the browser itself. Copy the one-time code it prints, then open `https://github.com/login/device` in the Windows browser.
2. **Create the repo** (M0), from the project folder with `main` committed. It's **public** (D-005): check `git log -p` for anything that mustn't be published before running this.
   ```bash
   gh repo create {{owner}}/{{repo}} --public --source=. --remote=origin --push
   ```
3. **Merge settings (D-001):** squash merges only, the PR title and description become the squash commit, branches are deleted after a merge.
   ```bash
   gh api -X PATCH repos/{{owner}}/{{repo}} \
     -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
     -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY \
     -F delete_branch_on_merge=true
   # Read them back:
   gh api repos/{{owner}}/{{repo}} --jq '{allow_squash_merge, allow_merge_commit, allow_rebase_merge, squash_merge_commit_title, squash_merge_commit_message, delete_branch_on_merge}'
   ```
4. **Ruleset on `main` (D-001):** changes only through PRs, the checks `check` and `pr-title` must pass, no force pushes or deletion. Apply it after `main` is pushed:
   ```bash
   gh api -X POST repos/{{owner}}/{{repo}}/rulesets --input - <<'JSON'
   {
     "name": "main",
     "target": "branch",
     "enforcement": "active",
     "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
     "rules": [
       { "type": "deletion" },
       { "type": "non_fast_forward" },
       { "type": "pull_request", "parameters": {
           "required_approving_review_count": 0,
           "dismiss_stale_reviews_on_push": false,
           "require_code_owner_review": false,
           "require_last_push_approval": false,
           "required_review_thread_resolution": false } },
       { "type": "required_status_checks", "parameters": {
           "strict_required_status_checks_policy": false,
           "required_status_checks": [ { "context": "check" }, { "context": "pr-title" } ] } }
     ]
   }
   JSON
   # Read back the rules that now apply to main:
   gh api repos/{{owner}}/{{repo}}/rules/branches/main --jq '.[].type'
   ```
   Zero required approvals, because a one-person project can't approve its own PRs; the checks are the gate. The check names are the job names in `ci.yml` and `pr.yml`: rename a job and the ruleset must change with it.
5. **Secrets:** {{none yet | each secret the publish step needs, how to create it, and `gh secret set NAME -R {{owner}}/{{repo}}` (reads the value from stdin; never put it on the command line)}}. Check with `gh secret list -R {{owner}}/{{repo}}`: it shows names and dates, never values. Secrets are hidden in Actions logs of a public repo, but anything a step prints in another form (encoded, split) is not.
6. **Actions cost:** standard runners are free on a public repo (reference.md §1).

---

## 4. Development loops and commands

| Loop | Command | Use for |
|---|---|---|
| **Tests** | `{{check command}}` | Every change. CI also runs it on Linux for every push. |
| **Run locally** | `{{run command}}` | {{Most work}} |
| **CI build** | Actions → `release.yml` → *Run workflow* on the milestone branch: `kind=dev` publishes a dev build (CI picks the number), `kind=test` makes a short-lived artifact. Same from the terminal: `gh workflow run release.yml --ref <branch> -f kind=dev`. Backup: push a dev tag `vX.Y.Z` on the milestone branch (number from `tools/release/version.sh next-dev`). Details: [ci-guide.md](ci-guide.md). | The real build. Required for milestone "Done when" checks. |

Other commands:

| Command | What it does |
|---|---|
| `tools/release/version.sh current\|next-dev\|next-release BUMP\|pending-bump` | Version numbers per D-002 (run `git fetch origin --tags` first). `printf 'feat: x' \| tools/release/version.sh bump-of` checks a PR title. Full guide: [ci-guide.md](ci-guide.md). |
| `tools/release/test.sh` | Tests the release scripts in throwaway repos (CI runs it, plus shellcheck). |
| `gh run watch` / `gh run list --workflow release.yml` | Follow a workflow run from the terminal. |

---

## 5. Secrets and sensitive data

| Item | Where it lives | Milestone |
|---|---|---|
| {{...}} | {{GitHub secret / password manager / runtime config on the device / nowhere (read fresh, kept in memory)}} | {{M?}} |

**Never** commit secrets, tokens, `.env` files, logs, unsanitized recordings, or anything that identifies a person or place (D-005).

---

## 6. Checklists
<!-- kickoff: Only for steps that depend on a place, a device, or a moment (a visit, device setup, launch day): "Before leaving" and "On site" checkbox lists. Delete this section if there are none. -->
