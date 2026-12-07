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

## Secret scanner: gitleaks is the default

Suggest `gitleaks` for the local hook and the CI history scan unless the repo already uses another scanner. It is free, a single binary, installable with mise, and the commands are the ones in the starter assets: `gitleaks git --staged --redact` in the hook and `gitleaks git --redact --no-banner` in CI. The README documents the pre-commit framework; the `gitleaks git --staged` form above is not shown there, so confirm it with `gitleaks git --help` on the installed version (it was present on 2026-12-06).

**Maintenance status (checked 2026-12-06).** The [gitleaks README](https://github.com/gitleaks/gitleaks) says it is feature complete, that no new features are being merged, and that future releases will be security patches only. It says the author is shifting focus to [Betterleaks](https://github.com/betterleaks/betterleaks). That is maintenance mode: it keeps working and gets security fixes, but will not gain detection rules or sources.

**Betterleaks as the likely successor.** The [Betterleaks README](https://github.com/betterleaks/betterleaks) says it is maintained by the people who made Gitleaks, including the original author. As of 2026-12-06 its latest stable release was v1.10.1, v2 was still at release-candidate stage (its README says package managers and the Docker `latest` tag may still provide v1 until the first stable v2), and v2 has a [migration guide](https://github.com/betterleaks/betterleaks/blob/main/docs/v2_migration.md) because the CLI, config, report format and SDK changed. mise lists both tools. "Likely successor" is an inference from those statements; neither README says gitleaks will be retired or promises drop-in compatibility.

What to tell the user:

- Gitleaks is fine to adopt now. Pin its version in the hooks and CI, and expect no new features.
- Betterleaks is worth watching. Suggest moving once v2 is stable and the migration guide shows nothing the repo relies on (custom `.gitleaks.toml` rules, report format) breaks. Until then, switching costs time and may track release-candidate software.
- Re-check both projects about once a year, or when a scanner misses a secret type the user cares about. Update the date above when you do.

## Secrets already in history

A secret that was ever committed stays in history. Deleting the file is not enough: rotate the credential first, then decide whether to rewrite history (a destructive step that needs the user's yes).
