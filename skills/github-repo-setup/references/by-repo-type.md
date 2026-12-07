# What each repo type usually wants

Read this when picking hooks, CI steps and recipes for a repo, or when judging whether an audit gap matters. These are starting points: if the repo's docs choose differently, follow the repo. The tool names were checked against their own docs only partly (2026-12-06); see "Not verified".

Every type gets the same base, then adds its language tools:

- A `lefthook.yml` with a `gitleaks git --staged --redact` hook and a Conventional Commits `commit-msg` hook, plus the language's formatter and linter on staged files.
- One CI job (named `checks` in the assets) that runs the same checks on every file, a history secret scan and a PR-title check.
- A ruleset on the default branch, squash-only merge and Dependabot at a monthly interval (the `dependency-updates` skill covers the last).
- A `justfile` when there is more than one thing to run.

| Repo type | Add to the base | `justfile` recipes | Conventional Commits |
| --- | --- | --- | --- |
| Node or TypeScript app or library | Prettier, ESLint, `tsc --noEmit`; tests in CI; `npm ci`; pin Node in `mise.toml` or `.nvmrc` | `install`, `dev`, `build`, `test`, `lint`, `typecheck`, `format`, `check` | Recommended, especially for a published library |
| Python | `ruff check` and `ruff format --check`; tests in CI; `uv sync --locked` or the repo's installer; pin Python in `.python-version` | `install`, `test`, `lint`, `format`, `check` | Recommended |
| Shell scripts | `shellcheck`, `shfmt -d`; `bash -n`; keep scripts compatible with the oldest bash you support (macOS ships 3.2) | `lint`, `format`, `test`, `check` | Optional |
| Docs or Markdown only | `markdownlint-cli2`, Prettier for Markdown; a link check in CI if links matter | usually none; `lint` only if wanted | Optional; `docs:` for everything is fine |
| Infrastructure (Pulumi, Terraform, OpenTofu) | `terraform fmt -check` and `validate`, or `pulumi preview` read-only; `actionlint`; never apply in a recipe or hook | `fmt`, `validate`, `plan` or `preview` (read-only), `check` | Recommended |
| Monorepo or several apps | One set of hooks at the root limited by `glob`; one `justfile` argument to pick the project (`just test api`) | `dev-<app>`, `test <project>`, `check` | Recommended, with scopes named after the packages |
| GitHub Actions or workflow-heavy repo | `actionlint`; pin third-party Actions to a full SHA; read-only `permissions` | `lint`, `check` | Recommended |
| Data or notes repo (large files) | `.gitattributes` or Git LFS for large files; gitleaks still on; formatters only for the text files | usually none | Optional |

## How to judge the fit

- **Solo, small repo:** the base plus the language linter is plenty. Suggest approvals at 0, a ruleset with a required `checks` job, and hold back the rest as options.
- **Team repo:** add required approvals, thread resolution and `CODEOWNERS` if different people own different areas.
- **Public repo:** secret scanning and push protection are on by default; add `SECURITY.md` and a `LICENSE`.
- **Private repo, no paid security add-on:** the local and CI gitleaks scans carry the weight; say so.
- **Library or app that releases versions:** Conventional Commits pay off most here, since a changelog or release tool can read the types.

## Hook shape

Keep hooks fast and deterministic: run them in parallel, limit each with `glob`, pass `{staged_files}`, use only tools the repo pins, and make no network calls. Anything that takes about ten seconds or needs Docker or a service belongs in CI or `just check`. Prefer hooks that check and fail (`--check`, `-d`) over hooks that rewrite files, unless the repo says its formatter fixes and re-stages. Starters are in [../assets/](../assets/): `lefthook.node.yml`, `lefthook.python.yml`, `lefthook.shell.yml` and `lefthook.docs.yml`, plus `lefthook.base.yml` for the common hooks. Combine them for a mixed repo, and keep only the commands whose tools the repo uses.

## Not verified

The docs were not opened of eslint, prettier, ruff, shellcheck, shfmt, markdownlint-cli2, actionlint or terraform, and the just manual's conventions page. The tool choices above are common practice, not checked claims. Look each one up before presenting a flag as current, and look up its latest version before pinning it.
