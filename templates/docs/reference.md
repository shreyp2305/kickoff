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

Carried over from earlier projects with the date each was checked; re-check the old ones when they matter.

| Fact | Status |
|---|---|
| Free plan, private repos: included Actions compute is a **dollar amount, $12/month** (≈ 2,000 Linux 2-core minutes, ≈ 1,200 Windows 2-core minutes), **500 MB artifact storage** (shared with Packages), **10 GB Actions cache per repo**. Public repos: standard runners free. | official, checked 2026-12-05 (docs.github.com billing: "GitHub Actions", "Actions runner pricing") |
| Per-minute rates: **Linux 2-core $0.006**, **Windows 2-core $0.010**. Each job is rounded **up** to a whole minute. | official, checked 2026-12-05 |
| Branch protection **and** rulesets on a **private** repo need a paid plan: the API returns 403 "Upgrade to GitHub Pro or make this repository public to enable this feature." On Free, required checks and "no direct pushes to main" are conventions only. | observed 2026-12-05 (`gh api …/branches/main/protection`, `…/rulesets`) |
| **Merge-method settings work on a Free private repo**: squash only (`allow_merge_commit=false`, `allow_rebase_merge=false`), `squash_merge_commit_title=PR_TITLE`, `squash_merge_commit_message=PR_BODY`, `delete_branch_on_merge=true`, set with `gh api -X PATCH repos/<owner>/<repo>`. | observed 2026-12-05 (read back through the API) |
| A manual run (`workflow_dispatch`) only works for workflows whose file exists on the **default branch**. It can then be run against any branch. Tag- and push-triggered runs use the workflow file from the pushed commit. | official, checked 2026-12-05 (docs.github.com: "Triggering a workflow"); observed 2026-12-06 (the *Run workflow* button appeared once `release.yml` was on `main`) |
| Events caused by **`GITHUB_TOKEN`** (e.g. a tag a workflow pushes with it) **start no new workflow runs**, except `workflow_dispatch` and `repository_dispatch`. | official, checked 2026-12-05; observed 2026-12-06 (a release tag created by CI started no run) |
| A `run:` step **without** `shell:` runs as `bash -e {0}`: **no `pipefail`**, so `a \| tee x` passes even when `a` fails. With `shell: bash` it's `bash --noprofile --norc -eo pipefail {0}`. | observed 2026-12-05 (run log) |
| `shellcheck` is preinstalled on `ubuntu-latest`. It reads `x=patch` as running the `patch` command (SC2209), so quote such string values. | observed 2026-12-05 |
| Pushing files under `.github/workflows/` with a `gh`/OAuth token needs the **`workflow` scope**. Fix: `gh auth refresh -s workflow`. | well known; observed working with the scope 2026-12-05 |
| Release assets in a private repo need a GitHub login to download. | well known |
| GitHub Pages for a **private** repo needs a paid plan. | unverified. Check if the project wants Pages. |
| Collaborators on a **personal-account** private repo get write (push) access; finer roles need an organization. | unverified. Check when the first collaborator is invited. |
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
