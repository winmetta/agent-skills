# Checklist

Read this when you need the detail behind a check: what it looks at, why it matters, and the pros, cons and cost of leaving it for the suggestion. Every item is a suggestion. A repo that differs on purpose is fine; give the trade-offs and let the user decide.

Sources were checked on 2026-12-06 against GitHub Docs: [About rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets), [REST: rules](https://docs.github.com/en/rest/repos/rules), [Configuring commit squashing](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/configuring-commit-squashing-for-pull-requests) and [GitHub security features](https://docs.github.com/en/code-security/getting-started/github-security-features). Re-check before relying on a detail that may have changed.

## Contents

1. Default branch protection
2. Merge settings
3. Security settings
4. Local checks
5. CI
6. Commits and pull requests
7. Housekeeping files

## 1. Default branch protection

**Check id: `ruleset`.** An active ruleset (or classic protection) targets the default branch.

- Suggestion: a ruleset that blocks deleting the branch and force pushes, and requires changes through a pull request.
- Pros: nobody rewrites or loses history by accident, every change leaves a PR with its checks and discussion. Rulesets stack (the most restrictive rule wins), can be switched off without deleting, and anyone with read access can see them.
- Cons: small changes now need a branch and a PR, and a broken CI job blocks everything until fixed. A mistaken rule can lock out the maintainers.
- Leaving it: one bad `git push --force` or a deleted default branch is the risk. Fine for a throwaway repo.
- Classic branch protection does the same job but allows only one rule per branch. Suggest rulesets for new repos; do not push users to migrate a working classic rule unless they want stacked rules or bypass actors.

**Check id: `required-checks`.** The ruleset requires a status check, and the check has run before.

- Pros: a PR cannot merge while formatting, lint, tests or the secret scan fail.
- Cons: the check name must match exactly. A job renamed in the workflow stays "expected" forever and blocks merges.
- Gotcha: `integration_id` pins which app may report the check. The Actions app avoids spoofing but a wrong id blocks every merge. Omitting it accepts any source.

**Check id: `approvals`.** Required approving reviews.

- 0 approvals with a PR required: CI and resolved review threads gate the merge, one person can still merge. Right for a solo maintainer or a small trusted team.
- 1 or more: a second person reviews every change. Right when several people can merge, at the cost of waiting on reviewers.
- Stale approvals dismissed on push means new commits need a fresh look. Requiring thread resolution means reviewer comments cannot be skipped. Both add friction; both are cheap on small PRs.

**Check id: `bypass`.** Who may skip the rules.

- No bypass: admins follow the same rules, so the protection is real for everyone. A broken CI job or an urgent fix means editing the ruleset first.
- Admin bypass: a quick way out for typo fixes and docs. It depends on discipline, and a bypassing push skips CI, review and the secret scan.
- Suggest what the repo's own docs say. If they disagree with each other, point that out.

## 2. Merge settings

**Check id: `merge-methods`.** Which merge buttons exist.

- Suggestion for most small repos: squash merge only, branch deleted after merge. Long discussion in [merge-strategy.md](merge-strategy.md).
- Pros of fewer methods: one predictable history, no accidental merge commits.
- Cons: squash loses intermediate commits and makes stacked PRs awkward.

**Check id: `squash-message`.** What the squash commit says: `squash_merge_commit_title` and `squash_merge_commit_message`.

- Suggestion: title from the PR title, message from the PR description (`PR_TITLE`, `PR_BODY`).
- Pros: the commit on the default branch is the PR text a reviewer already read. With Conventional Commits the PR title is the commit subject, so one check covers it.
- Cons: if the PR description is long or has template text, it all lands in `git log`. GitHub's default for a single-commit PR is that commit's message, which is different.

**Check id: `delete-branch`.** `delete_branch_on_merge`.

- Pros: no pile of stale branches, and a merged branch cannot be reused by mistake.
- Cons: someone who wanted the branch must restore it (GitHub offers a button).

**Check id: `auto-merge`, `update-branch`.** Optional conveniences. Auto-merge can merge unreviewed work if checks are weak, so suggest it only when required checks are solid.

## 3. Security settings

Availability depends on visibility and plan; see [security.md](security.md).

**Check id: `secret-scanning`, `push-protection`.**

- Pros: GitHub blocks a push containing a known token pattern, and alerts on leaked ones.
- Cons: false positives need a bypass reason; on private repos it is a paid feature.
- Leaving it: rely on a local scan alone (gitleaks), which can be skipped.

**Check id: `dependabot-alerts`, `dependabot-updates`.** Alerts show known vulnerable dependencies; `.github/dependabot.yml` opens update PRs.

- Pros: security fixes arrive as PRs. Cons: update PRs cost review time, so suggest a monthly schedule with grouped minor and patch updates for a volunteer-run repo. The `dependency-updates` skill sets this up.

**Check id: `actions-permissions`.** `default_workflow_permissions` should be `read`, and each workflow should declare its own `permissions:`.

- Pros: a compromised workflow or action cannot write to the repo. Cons: workflows that push or comment need an explicit `permissions` block.

## 4. Local checks

These need files in the repo. The audit script cannot see them; look in the checkout.

**Check id: `lefthook`.** A `lefthook.yml` that runs checks on staged files before commit.

- Pros: problems show up in seconds, before a push; commit-message and secret checks catch mistakes early.
- Cons: every contributor must run `lefthook install` once and have the tools; slow hooks get bypassed. Keep them under about ten seconds and move slow checks to CI.
- Alternatives: pre-commit (Python-based, hooks pulled from repos), husky (Node only). Lefthook is one binary and works for any language.

**Check id: `secret-hook`.** `gitleaks git --staged --redact` in the pre-commit hook, and a history scan in CI.

- Pros: stops a token before it enters history, where deleting it later does not remove it. Free, one binary, works on private repos with no paid plan.
- Cons: needs the binary; occasional false positives need an allowlist; a hook can be skipped, so CI is the real check.
- Gitleaks is the default suggestion. It is in maintenance mode (security patches only) and its author is moving to Betterleaks, which is the likely successor. Maintenance status, sources and the date checked are in [security.md](security.md).

**Check id: `linters`.** The formatter and linter for the repo's languages, in [by-repo-type.md](by-repo-type.md). Prefer checking hooks (`--check`) to hooks that rewrite files, unless the repo's docs say a formatter fixes and re-stages.

**Check id: `markdownlint`.** `markdownlint-cli2` (and often Prettier for Markdown) for docs-heavy repos.

- Pros: consistent docs, fewer broken lists and headings. Cons: strict rules cause noise; start by disabling line length (MD013) and tune from there.

**Check id: `justfile`.** A `justfile` when the repo has more than one thing to run.

- Pros: typing `just` lists every task, so a newcomer learns the repo without reading the README; the same recipe names (`install`, `dev`, `test`, `lint`, `check`) work in every repo.
- Cons: one more tool to install and one more file to keep current. A single-purpose repo with one obvious command does not need it.
- Suggestion: bare `just` prints help only, every recipe has a doc comment, recipes wrap the repo's own commands, and nothing that changes live systems goes in a recipe. Starter: [../assets/justfile](../assets/justfile).

## 5. CI

**Check id: `ci-checks`.** One CI job that runs the same checks as the hooks on every PR.

- Pros: a skipped hook or a contributor without the tools cannot merge a failure; the job is the status check the ruleset requires. Cons: CI minutes, and the hook and CI tool versions must stay in step (pin the same versions in both).
- Suggestion: a job named `checks`, read-only `contents` permission, `fetch-depth: 0` so the secret scan can read history, Actions pinned to a full commit SHA. Starter: [../assets/ci-checks.yml](../assets/ci-checks.yml).

## 6. Commits and pull requests

**Check id: `conventional-commits`.** Commit subjects and PR titles like `feat(scope): description`.

- Pros: readable history, easy changelogs, and a squash merge turns the PR title into the commit, so checking the title is enough. Cons: contributors must learn the types, and a strict check rejects a typo-sized fix with a bad title.
- Style by repo type: libraries and apps benefit most (versioning and changelogs follow the types); docs-only and notes repos can use `docs:` for everything and may not need the check. Offer it as optional there.

**Check id: `pr-template`.** A pull request template with a short checklist.

- Pros: PRs explain why, not only what. Cons: ignored boilerplate when too long. Keep it short.

## 7. Housekeeping files

The audit's community profile read covers some of these. None are required; suggest the ones that fit.

- `README.md` and a `LICENSE` (public repos: no license means nobody may reuse the code; [choosealicense.com](https://choosealicense.com) compares them).
- `.gitignore`, `.editorconfig`, and a pinned toolchain (`mise.toml`, `.nvmrc`, `.python-version`).
- `SECURITY.md` (how to report a vulnerability), `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, issue templates. GitHub applies an organization's `.github` repo defaults to repos that lack their own copy, so check there before adding duplicates ([healthy contributions](https://docs.github.com/en/communities/setting-up-your-project-for-healthy-contributions)).
- `CODEOWNERS` when several people review different areas; skip it for a one-person repo.
