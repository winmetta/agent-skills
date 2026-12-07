---
name: github-repo-setup
description: "Set up a new GitHub repository, or audit an existing one, and suggest improvements with pros and cons: rulesets or branch protection, squash vs merge commits, secret scanning, Dependabot, a justfile, lefthook hooks, linters and formatters for the repo's language, secret checks with gitleaks, Conventional Commits and a CI checks job. Read-only audit with gh api; suggestions only, nothing is changed unless the user asks. Use when asked to create or bootstrap a GitHub repo, check, review or audit a repo's settings or branch protection, set up CI, hooks or commit rules for a repo, or choose a merge strategy, even if the user doesn't name these tools."
---

# GitHub Repo Setup

Two modes share one checklist:

- **Create:** walk the user through a good setup for a new repo.
- **Audit:** read an existing repo's setup and compare it with the checklist.

This skill **advises**. Every finding is a suggestion with pros and cons. The user may decline any of them, and a repo that differs on purpose is not wrong. Never apply a setting, push a file or open a PR unless the user asks for that specific change, and never nag about a suggestion the user already declined.

The repo's own rules win: read its `AGENTS.md`, `CONTRIBUTING.md` and README first, and treat what they say as the user's chosen defaults. If they conflict with a suggestion, say so and follow the repo.

## Steps

1. **Find out the situation.** Ask only what you cannot infer:
   - Create or audit? Which repo (`owner/name`)?
   - Visibility (public or private) and the GitHub plan, because secret scanning, push protection and rulesets depend on them (see [references/security.md](references/security.md)).
   - Repo type, from the files or the user: Node/TypeScript app, Python, shell scripts, docs or Markdown only, infrastructure code, monorepo, or a mix. Read [references/by-repo-type.md](references/by-repo-type.md) for what each type usually wants.
   - How many people work on it, and whether anyone besides the user reviews changes. A solo repo and a team repo want different rules.
2. **Audit mode: read the current setup.** Run the read-only script, then read its output:

   ```bash
   bash <skill-dir>/scripts/audit.sh owner/name
   bash <skill-dir>/scripts/audit.sh owner/name --branch main --json
   ```

   It prints one line per check as `matches`, `differs`, `choice` or `unknown`. `choice` is a setting the user decides (required approvals, bypass), shown with its value. `unknown` means GitHub did not let the token read it (see [references/audit-api.md](references/audit-api.md)). Say "could not check" and never read it as "off". Then look at the files in the local checkout (`justfile`, `lefthook.yml`, `.github/workflows/`, `.github/dependabot.yml`, linter configs) for what the API cannot see. Requires `gh` signed in (`gh auth status`); needs no other tool. The first line, `access`, is the signed-in account's role on the repo. If gh is signed out, the token is bad or the repo is not visible, the script stops and says which. Tell the user plainly when they are not signed in, or are signed in as the wrong account, and when their role is below admin: they can still read most settings, but an admin must apply any change, and some settings will show as `unknown`.
3. **Create mode: propose a setup.** First run `gh auth status` and `gh api repos/OWNER/NAME --jq .permissions` (or the audit script's `access` line once the repo exists) and tell the user if they are signed out or lack admin, before proposing settings they could not apply. Pick the pieces from [references/checklist.md](references/checklist.md) that fit the repo type, and show the user the list before writing anything. Starting files are in `assets/`: `ruleset.json`, `ci-checks.yml`, `lefthook.base.yml` plus one `lefthook.<type>.yml` per language, `justfile`, `markdownlint.json` and `conventional-commit.sh`. Adapt them, do not copy them blindly (the tool versions in them must be looked up again, see the gotchas).
4. **Report suggestions, not failures.** For each `differs` or missing item give:
   - what you found, in one line;
   - the suggested change;
   - the pros and the cons of making it, and what leaving it as it is costs;
   - the command or file that would apply it, shown but not run (reference commands are in [references/apply-settings.md](references/apply-settings.md)).

   Order them by how much they protect or save the user, and say which two or three matter most. Items that match need only one line. The pros and cons for each check are in [references/checklist.md](references/checklist.md). The squash-merge discussion is long enough to have its own file, [references/merge-strategy.md](references/merge-strategy.md).
5. **Apply only what the user picks.** Check the `access` line first: changing merge settings, security features and rulesets needs admin, so if the role is lower, say so and give the commands for an admin to run instead of trying. When they choose an item and the role allows it, make that one change, then check it took effect by reading it back. Settings, rulesets and secret-scanning changes are outward-facing: describe what will change and its impact, and wait for a clear yes for each. Files in the repo (hooks, a `justfile`, workflows) follow the repo's normal branch and PR rules.
6. **Remember declines only if asked.** If the user wants the audit to stay quiet about an item, record it where the repo already keeps such decisions (for example `AGENTS.md`), with the reason and the date. Do not invent a new config file for it.

## Gotchas

- **Absent is not off.** The repo API omits `security_and_analysis` without admin rights, and some endpoints return 403 or 404 for plan or permission reasons. Report `unknown`.
- **Look up versions.** Tool and Action versions in `assets/` are placeholders. Check the latest stable release from its source (`mise latest <tool>`, `gh api repos/<owner>/<action>/releases/latest`) before writing them into a repo, and pin third-party Actions to a full commit SHA with the version in a comment.
- **A required status check must exist before a ruleset requires it.** Add the CI job first, or every PR is blocked. Name the job the same as the ruleset's check (the assets use `checks`). A wrong `integration_id` also blocks every merge, and leaving it out accepts a check from any source; say which trade-off the suggestion makes.
- **Zero required approvals is a real choice.** A ruleset can require a PR with 0 approvals. That gives CI and review threads without blocking a solo maintainer, but it does not add a second pair of eyes. Offer both, with the trade-off.
- **A bypass list weakens protection and removes friction.** Whether admins may bypass is the user's call. Give the pros and cons from [references/checklist.md](references/checklist.md) and do not pick one.
- **Rulesets on a private repo may need a paid plan.** The docs do not say clearly for the Free plan. Say it is unverified and suggest testing it.
- **Hooks are advice, CI is the guard.** A local hook can be skipped or never installed, so every hook check should also run in CI.
- **Do not make secrets worse while setting up.** Never paste a token into a file, a command line or an issue. The audit script uses the user's own `gh` session and prints no credentials.

## Checks before you finish

- Each suggestion has pros, cons and the cost of leaving it. None is phrased as a requirement unless the repo's own docs require it.
- Nothing was changed that the user did not choose. If you changed something, you read it back.
- `unknown` items are listed as "could not check", with what access would settle them.
- Tool versions in anything you wrote were looked up, not remembered.
