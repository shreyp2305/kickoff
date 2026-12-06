# Reference: external facts

Facts about systems we don't control: {{the outside systems}}, and GitHub.
Every fact has a **status** so nobody builds on a guess:

- **official**: from the vendor's own documentation
- **observed**: we saw it ourselves (request made, device tested)
- **community**: forums or third-party projects. Plausible, but **verify before relying on it**.
- **unverified**: general knowledge, not confirmed. **Verify in the milestone listed.**

When you confirm or disprove something, update the entry with the date and how you checked. Prices and limits change: re-check anything older than about six months before relying on it.
Last research pass: **{{date}}**.

---

## 1. GitHub

Each fact shows the date it was checked; re-check old ones when they matter.

| Fact | Status |
|---|---|
| **Public repos: standard GitHub-hosted runners are free** (no minute limit). Private repos on Free get a monthly allowance instead (checked 2026-12-05: $12 of compute, ≈ 2,000 Linux minutes, 500 MB artifact storage). | official, checked 2026-12-05 (docs.github.com billing: "GitHub Actions", "Actions runner pricing") |
| **Branch protection and rulesets are available on Free for public repos.** On a private Free repo the API refuses with 403 "Upgrade to GitHub Pro or make this repository public to enable this feature." | inference from that message, observed 2026-12-05 on a private repo. Verify in M0 by applying the ruleset (setup.md §3). |
| Ruleset API: `POST /repos/{owner}/{repo}/rulesets` with rules `deletion`, `non_fast_forward`, `pull_request`, `required_status_checks`; `~DEFAULT_BRANCH` targets the default branch; `GET /repos/{owner}/{repo}/rules/branches/main` lists the rules in effect. Rulesets apply to admins unless they're on the bypass list. | unverified (general knowledge). Verify in M0. |
| A required status check matches a **check run name** (the job name) on the PR's head commit, from any workflow. **A job skipped by `if:` reports success** and satisfies the requirement, so required job names must be unique and never skipped. | unverified (general knowledge). Verify in M0 with the first PR. |
| **Merge-method settings**: squash only (`allow_merge_commit=false`, `allow_rebase_merge=false`), `squash_merge_commit_title=PR_TITLE`, `squash_merge_commit_message=PR_BODY`, `delete_branch_on_merge=true`, set with `gh api -X PATCH repos/<owner>/<repo>`. | observed 2026-12-05 (read back through the API) |
| A manual run (`workflow_dispatch`) only works for workflows whose file exists on the **default branch**. It can then be run against any branch. Tag- and push-triggered runs use the workflow file from the pushed commit. | official, checked 2026-12-05 (docs.github.com: "Triggering a workflow"); observed 2026-12-06 (the *Run workflow* button appeared once `release.yml` was on `main`) |
| Events caused by **`GITHUB_TOKEN`** (e.g. a tag a workflow pushes with it) **start no new workflow runs**, except `workflow_dispatch` and `repository_dispatch`. | official, checked 2026-12-05; observed 2026-12-06 (a release tag created by CI started no run) |
| `pull_request` runs for PRs **from forks** get a read-only `GITHUB_TOKEN` and no secrets. `pull_request_target` runs with the base repo's secrets and must never check out and run PR code. | well known (docs.github.com: "Events that trigger workflows") |
| A `run:` step **without** `shell:` runs as `bash -e {0}`: **no `pipefail`**, so `a \| tee x` passes even when `a` fails. With `shell: bash` it's `bash --noprofile --norc -eo pipefail {0}`. | observed 2026-12-05 (run log) |
| `shellcheck` is preinstalled on `ubuntu-latest`. It reads `x=patch` as running the `patch` command (SC2209), so quote such string values. | observed 2026-12-05 |
| Pushing files under `.github/workflows/` with a `gh`/OAuth token needs the **`workflow` scope**. Fix: `gh auth refresh -s workflow`. | well known; observed working with the scope 2026-12-05 |
| `GET /repos/{owner}/{repo}/releases/latest` returns the newest release that is **not a pre-release or draft**; `GET …/releases` lists all, pre-releases included. Unauthenticated API calls are limited to 60 per hour per IP address. | well known. Verify before building an update check on it. |
| GitHub Pages is free for public repos (one site per repo). | well known |
| Pinned action versions used by the release kit (checkout, upload-artifact, download-artifact) | pinned 2026-12-05; refreshed {{date}} in M0 |

---

## 2. {{Outside system}}
<!-- kickoff: One section per outside system the project depends on (API, service, device, platform, store). A short line on what it is and its stability (official/unofficial, accepted risk with its decision), then a Fact | Status table. Record what the interview's research found, with statuses; leave verification to the milestone that needs it. Recordings go to fixtures/<system>/<date>/ (sanitized, D-005). -->

| Fact | Status |
|---|---|
| {{...}} | {{official / observed / community / unverified + date + how}} |

---

## Sources
- GitHub: [Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions) · [Triggering a workflow](https://docs.github.com/en/actions/using-workflows/triggering-a-workflow)
- {{System: links}}
