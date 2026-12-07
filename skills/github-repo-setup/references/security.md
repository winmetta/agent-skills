# Security features by visibility and plan

Read this before suggesting secret scanning, push protection or Dependabot, so the suggestion fits what the repo can actually use. Sources, checked 2026-12-06: [GitHub security features](https://docs.github.com/en/code-security/getting-started/github-security-features) and [About push protection](https://docs.github.com/en/code-security/secret-scanning/introduction/about-push-protection). Plans and pricing change; re-check them before you state a limit as fact.

## What the docs say

- **Public repos:** secret scanning alerts and push protection are on by default.
- **Private repos:** they need GitHub Secret Protection, a paid add-on available with Team and Enterprise. Repo-level push protection also needs it.
- **Dependabot alerts and security updates:** available through the repo settings; the audit reads them with the endpoints in [audit-api.md](audit-api.md). Dependabot version updates come from `.github/dependabot.yml`, not a setting.
- **Rulesets and classic branch protection on private repos with the Free plan:** not stated clearly. The protected-branches API page says private repos need Pro, Team or Enterprise, and the rulesets page names Team and Enterprise. Say it is unverified and suggest a test (create the rule and read it back).

## What to suggest when the feature is unavailable

- **Private repo, no Secret Protection:** the local `gitleaks git --staged --redact` hook plus a CI scan of the history (`gitleaks git --redact --no-banner`) is the only guard. Pros: free, works anywhere. Cons: a hook can be skipped, so CI is the real check; it finds patterns, not every secret.
- **Free plan, no rulesets on a private repo:** CI still runs, but nothing forces a PR. Say so; the suggestion is to rely on the team's habit, or consider a plan change, and let the user decide.

## Gitleaks notes

- The README documents the pre-commit framework. `gitleaks git --staged` is what the org's hooks use; confirm it with `gitleaks git --help` on the installed version.
- The README says gitleaks is feature-complete and gets security patches only, and that the author is moving to a successor. That is not urgent, but pin the version and re-check it each year.
- A secret that was ever committed stays in history. Deleting the file is not enough: rotate the credential first, then decide whether to rewrite history (a destructive step that needs the user's yes).
