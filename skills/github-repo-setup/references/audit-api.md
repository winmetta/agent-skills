# Reading a repo's setup (read-only)

Read this when `scripts/audit.sh` reports `unknown`, or when you need an endpoint the script does not cover. Everything here is a GET; no call changes anything. Sources, checked 2026-12-06: GitHub REST docs for [repositories](https://docs.github.com/en/rest/repos/repos), [rules](https://docs.github.com/en/rest/repos/rules), [branch protection](https://docs.github.com/en/rest/branches/branch-protection), [community metrics](https://docs.github.com/en/rest/metrics/community) and [Actions permissions](https://docs.github.com/en/rest/actions/permissions).

The docs do not say exactly when each endpoint returns 403 or 404 for a non-admin token or a Free private repo. That is why the script treats any of them as `unknown`, not as a failure. To settle one, retry with an admin token.

| Setting | Call | Notes |
| --- | --- | --- |
| Your role on the repo | same call, `permissions` | `admin`, `maintain`, `push`, `triage`, `pull`. Changing repo settings needs admin; whether `maintain` is enough for rulesets and security features is not stated in the docs, so treat admin as required. |
| Merge methods, branch deletion, squash message | `gh api repos/O/R` | Fields `allow_squash_merge`, `allow_merge_commit`, `allow_rebase_merge`, `delete_branch_on_merge`, `squash_merge_commit_title`, `squash_merge_commit_message`, `allow_auto_merge`, `allow_update_branch`. `default_branch` is here too. |
| Secret scanning, push protection | same call, `security_and_analysis` | Returned only with admin permission. If the key is absent, the answer is `unknown`, not off. |
| Rulesets | `gh api repos/O/R/rulesets`, then `.../rulesets/ID` | The list shows names and enforcement. Rules appear in the single-ruleset call. `bypass_actors` appears only with write access to rulesets. |
| Rules that apply to a branch | `gh api repos/O/R/rules/branches/BRANCH` | Effective active rules only; rulesets set to `evaluate` or `disabled` are left out. The branch need not exist; no wildcards. |
| Classic protection | `gh api repos/O/R/branches/BRANCH/protection` | 404 here does not by itself mean "unprotected"; check the message, and check rulesets as well. |
| Dependabot alerts | `gh api repos/O/R/vulnerability-alerts` | 204 enabled, 404 not enabled. Needs admin read. |
| Dependabot security updates | `gh api repos/O/R/automated-security-fixes` | `{enabled, paused}`. |
| Dependabot version updates | file `.github/dependabot.yml` | Not in the settings API. Check the file exists on the default branch. |
| Community files | `gh api repos/O/R/community/profile` | `health_percentage` and which of license, README, CONTRIBUTING, code of conduct, issue and PR templates exist. Not SECURITY.md or CODEOWNERS. Not for forks. |
| Workflow token defaults | `gh api repos/O/R/actions/permissions/workflow` | `default_workflow_permissions` (`read` or `write`) and `can_approve_pull_request_reviews`. |
| Actions policy | `gh api repos/O/R/actions/permissions` | Whether Actions is enabled and which actions are allowed. |

Classic tokens need the `repo` scope. Organization-level equivalents need `admin:org`.

## Reading the answers

- A ruleset that is `active` and lists `deletion`, `non_fast_forward`, `pull_request` and `required_status_checks` rules matches the usual suggestion. The `pull_request` rule's parameters hold `required_approving_review_count`, `allowed_merge_methods`, `dismiss_stale_reviews_on_push` and `required_review_thread_resolution`.
- `required_status_checks` entries have a `context` and an optional `integration_id`. A check name that no workflow produces blocks every merge.
- Several rulesets can apply at once and the most restrictive rule wins, so read the effective rules for the branch, not just one ruleset.
- When the API says nothing, ask the user to look at Settings in the browser, or use an admin token. Do not guess.
