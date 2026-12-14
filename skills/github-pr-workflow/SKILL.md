---
name: github-pr-workflow
description: "End-to-end autonomous AI agent workflow for making changes in a GitHub repository: pick the main worktree when clean or a sibling linked worktree when dirty, implement the change, run local-change-review before committing with Conventional Commits, open and maintain the PR with pr-description, run local-pr-review until the bot approves with a thumbs-up, merge safely when CI and review pass, and clean up the branch and worktree. Runs auto-commit and auto-merge by default, and supports manual confirmation gates (no-auto, auto-commit only, auto-merge only, or auto-commit and auto-merge) when the user asks to review before committing or merging. Use when an agent should implement a feature, fix, chore, CI, test, refactor or docs change through a GitHub PR, or manage worktrees and post-merge cleanup."
---

# GitHub PR Workflow

An end-to-end workflow for AI agents making changes in a GitHub repository (feature, fix, chore, CI, test, docs, refactor): isolate work safely, review before committing, open a squash-ready pull request, address automated PR review until the bot approves with 👍, merge safely when all gates pass, and clean up.

A repository's own `AGENTS.md` / `CONTRIBUTING.md` override this skill where they specify different branch conventions, checks or merge rules. Higher-priority safety rules (production changes, cloud writes, repository settings/rulesets, published releases, or an explicit user instruction) always take precedence over auto-merging.

## Automation modes

Default mode is **auto commit and auto merge** (end-to-end autonomous). The user may choose any of four modes for a task, or ask to review before committing and/or before merging:

| Mode                                   | Before `git commit`                                                                             | Before `gh pr merge`                                                                                          |
| -------------------------------------- | ----------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| **Auto commit & auto merge** (default) | Commit automatically after clean `local-change-review`.                                         | Merge automatically once CI, bot 👍 and all gates pass.                                                       |
| **Auto commit only**                   | Commit automatically after clean `local-change-review`.                                         | Stop once CI and bot 👍 pass; ask the user to review and confirm the merge.                                   |
| **Auto merge only**                    | Run `local-change-review`, then stop and ask the user to review changes and confirm committing. | After commit confirmation, push, run `local-pr-review` until 👍, and merge automatically once all gates pass. |
| **No auto commit or merge**            | Run `local-change-review`, then stop and ask the user to review changes and confirm committing. | Stop once CI and bot 👍 pass; ask the user to review and confirm the merge.                                   |

If the user asks to review before commit, before merge, or both (for example "let me review before committing", "open the PR but don't merge", or "no auto commit/merge"), pause at the requested gate and wait for explicit confirmation before running `git commit` or `gh pr merge`. Fix-up commits that address `local-pr-review` bot findings on an open PR follow the same commit gate when the user asked to review every commit; otherwise they proceed automatically.

## Automation modes

Default mode is **auto commit and auto merge** (end-to-end autonomous). The user may choose any of four modes for a task, or ask to review before committing and/or before merging:

| Mode                                   | Before `git commit`                                                                             | Before `gh pr merge`                                                                                          |
| -------------------------------------- | ----------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| **Auto commit & auto merge** (default) | Commit automatically after clean `local-change-review`.                                         | Merge automatically once CI, bot 👍 and all gates pass.                                                       |
| **Auto commit only**                   | Commit automatically after clean `local-change-review`.                                         | Stop once CI and bot 👍 pass; ask the user to review and confirm the merge.                                   |
| **Auto merge only**                    | Run `local-change-review`, then stop and ask the user to review changes and confirm committing. | After commit confirmation, push, run `local-pr-review` until 👍, and merge automatically once all gates pass. |
| **No auto commit or merge**            | Run `local-change-review`, then stop and ask the user to review changes and confirm committing. | Stop once CI and bot 👍 pass; ask the user to review and confirm the merge.                                   |

If the user asks to review before commit, before merge, or both (for example "let me review before committing", "open the PR but don't merge", or "no auto commit/merge"), pause at the requested gate and wait for explicit confirmation before running `git commit` or `gh pr merge`. Fix-up commits that address `local-pr-review` bot findings on an open PR follow the same commit gate when the user asked to review every commit; otherwise they proceed automatically.

## Companion skills

This workflow orchestrates three companion skills (install them from the same catalog if missing, or refresh old copies):

- **`local-change-review`** — pre-commit review ("Before a commit" loop).
- **`pr-description`** — PR title and structured description.
- **`local-pr-review`** — bot-posted PR review ("Fix the findings until the bot approves" loop).

## Terms

- **Main worktree:** the directory `git worktree list` prints first (the original clone).
- **Workspace directory:** the parent of the main worktree, holding sibling repositories (`<workspace>/<repo_a>`, `<workspace>/<repo_b>`, …).
- **Remote and default branch:** discover the repository's remote (usually `origin`) and default branch rather than assuming `main`. Check `git symbolic-ref --short refs/remotes/<remote>/HEAD` (gives `<remote>/<default>`); if unset, run `git remote set-head <remote> --auto` first.

## 1. Pick where to work

1. If the session already runs inside a linked worktree (`git rev-parse --git-dir` differs from `git rev-parse --git-common-dir`), keep working there and skip to step 2.
2. Check whether the main worktree is **clean**. It is clean only when **all** of these hold:
   - it is on `<default>` (not another local branch, not a detached HEAD);
   - `git status --porcelain` prints nothing (no staged, unstaged, untracked or conflicted files);
   - `<default>` has no local-only commits: `git rev-list --count <remote>/<default>..<default>` is `0` after `git fetch <remote>`;
   - no git operation is in progress: none of `MERGE_HEAD`, `CHERRY_PICK_HEAD`, `REVERT_HEAD`, `BISECT_LOG`, `rebase-merge` or `rebase-apply` exists under `git rev-parse --git-dir`.

   Being **behind** `<remote>/<default>` does not make it dirty: pull the latest commits first (step 1a).

   Anything else makes the main worktree **dirty**: work in a new sibling linked worktree (step 1b). Whoever left that state may still need it, so never stash, discard, commit, push, switch away from or "clean up" the main worktree to make room.

### 1a. Clean main worktree

```bash
git pull --ff-only <remote> <default>
git switch -c <branch>
```

If `pull --ff-only` fails, treat the main worktree as dirty and use step 1b; never reset or rebase it.

### 1b. Dirty main worktree: sibling linked worktree

Create the worktree as a sibling of the main worktree, directly in the workspace directory. Placing it there means a developer who opens the workspace directory as a folder in an editor such as VS Code sees every repository and every linked worktree in one window, making the new branch's changes easy to inspect beside the main checkout. Never create a worktree in `/tmp`, a hidden/home scratch directory, or nested inside another repository.

Name the folder `<workspace>/<repo_name>--<cleaned_branch>`:

- `<repo_name>` is the main worktree's folder name.
- `<cleaned_branch>` is the branch name with every character outside `A-Z a-z 0-9 . _ -` replaced by `_` (so `/` becomes `_`). For example, `feat/add-login` in `my-app` becomes `my-app--feat_add-login`.

Different branches can clean to the same folder name (`feat/a` and `feat_a` both produce `<repo_name>--feat_a`), so check before creating and pick a new branch name if either the branch or folder is taken. Run from the main worktree so `..` is the workspace directory:

```bash
git fetch <remote>
base=feat/add-login   # desired branch name
branch=$base
n=1
while :; do
  cleaned=$(printf '%s' "$branch" | sed 's/[^A-Za-z0-9._-]/_/g')
  dir="../<repo_name>--$cleaned"
  taken=
  git show-ref --verify --quiet "refs/heads/$branch" && taken=1
  git show-ref --verify --quiet "refs/remotes/<remote>/$branch" && taken=1
  [ -e "$dir" ] && taken=1
  git worktree list --porcelain | grep -Fqx "worktree $(cd .. && pwd -P)/<repo_name>--$cleaned" && taken=1
  [ -z "$taken" ] && break
  n=$((n + 1))
  branch="$base-$n"
done
git worktree add "$dir" -b "$branch" "<remote>/<default>"
```

On a conflict the loop moves to `<base>-2`, `<base>-3`, … until both the branch and the folder are free. Never reuse, delete or take over an existing branch or folder: it may be someone's unfinished work. If an existing branch is the exact change you were asked to continue, ask the user before creating a new one.

Then:

- Tell the user in the same reply what made the main worktree dirty, that you created the linked worktree, its path, and if the branch name changed.
- Install dependencies inside the linked worktree using the repo's own commands; never symlink `node_modules` or build directories from the main worktree.
- Run all edits, checks, commits and pushes from the linked worktree, using the final `$branch` for the PR and cleanup.

## 2. Implement, review locally and commit

1. Follow the repo's `AGENTS.md` / `CONTRIBUTING.md` for code conventions, linters, tests, hooks and branch names (default: `<type>/<short-description>` using a Conventional Commits type such as `feat`, `fix`, `chore`, `ci`, `test`, `docs`, `refactor`).
2. Make the change and run the repo's local checks (lint, typecheck, tests, build).
3. Run the **`local-change-review`** skill ("Before a commit" steps) on the changes, fix every finding and review again until clean.
4. **Commit gate:** if the mode is **auto commit** (default, or auto commit only), commit once the review is clean, the change is unambiguous, and no requirement clarification is needed from the user. If the user asked to review before committing (auto merge only, or no auto commit/merge), or if requirements are unclear or could be read two ways, present the diff summary and wait for the user's explicit confirmation before running `git commit`.
5. Write commit messages in [Conventional Commits](https://www.conventionalcommits.org/) format: `<type>(<optional scope>): <description>` (imperative, e.g. `fix(auth): refresh expired session token`).

## 3. Push and open (or update) the pull request

For repositories that squash-merge, the PR title and description become the single commit on `<default>`, so keep them clear and accurate:

1. Push the branch (`git push -u <remote> <branch>`). Never force-push unless the user explicitly asks.
2. Write the PR title and description using the **`pr-description`** skill, merged with `.github/pull_request_template.md` if the repo has one:
   - **Title:** Conventional Commits format (`<type>(<optional scope>): <description>`), imperative, describing the whole PR (not just the last commit), ending with the head branch in square brackets (e.g. `feat(auth): add passkey sign-in [feat/passkey-sign-in]`). Keep the part before the bracketed branch under ~70 characters; do not add the PR number (the host appends it on squash merge).
   - **Description:** plain language for a reader viewing `git log` on `<default>`; do not paste intermediate commit lists. In public repos, never include secrets, personal data or private links.
3. Whenever fixes or new commits change the PR's scope, update the title and description (`gh pr edit`) before merging.
4. If your client supports PR auto-fix (such as Claude desktop's Auto-fix), enable it on PRs you open so CI failures and new review comments wake the session; otherwise monitor CI and review threads yourself.

## 4. Automated PR review loop (`local-pr-review`)

1. After every push to the PR branch — including the push that opens the PR — run the **`local-pr-review`** skill headless with `--post` using your agent engine, so the PR receives a review from the configured GitHub App bot.
2. Follow the skill's "Fix the findings until the bot approves" loop: fix every real finding, commit (Conventional Commits), push, reply on each thread, resolve threads, and re-run the review until the bot adds its 👍 reaction and no review thread is unresolved.
3. Update the PR title and description if the fixes changed the scope.
4. Stop and ask the user if a finding requires a design or product decision, if CI fails for a reason you cannot fix, or if the 👍 does not appear after three rounds.

## 5. Merge when all gates pass

Check that **all** of these hold before merging:

- the bot's 👍 reaction is on the PR and no review thread is unresolved;
- CI checks pass (`gh pr checks <n> --repo <owner>/<repo>`);
- the PR's head commit is the reviewed commit;
- the scope is unambiguous and no user clarification is needed;
- no higher-priority approval rule blocks merging (production systems, cloud writes, repository settings/rulesets, published releases).

- **Auto merge modes** (default, or auto merge only): merge automatically once all checks above hold.
- **Manual merge modes** (auto commit only, or no auto commit/merge, or whenever the user asked to review before merging): report the PR link, CI status and bot 👍, and wait for the user's explicit confirmation before merging.

Never merge past a failing check, an open review thread, or an unresolved question. Merge with `--match-head-commit` so a commit pushed after your check cannot be merged unreviewed:

```bash
gh pr merge <n> --repo <owner>/<repo> --squash --match-head-commit <head-sha>
```

## 6. Clean up after merging and suggest next steps

Run cleanup only after verifying the PR is merged (`gh pr view <n> --repo <owner>/<repo> --json state,mergedAt,headRefOid,mergeCommit`):

1. **Verify before deleting.** Confirm the local branch tip (`git rev-parse <branch>`) matches the merged PR's `headRefOid` with no extra local commits. After a squash or rebase merge, `git branch -d` rejects deletion because the original commits are not ancestors of `<default>`; once verified merged with no extra commits, `git branch -D <branch>` is authorized. If the tip does not match, keep the branch and tell the user.
2. **If you worked in a linked worktree,** run from the main worktree:

   ```bash
   git worktree remove ../<repo_name>--<cleaned_branch>   # refuses if dirty: stop, never add --force
   git branch -D <branch>
   git fetch --prune <remote>
   ```

   Then update the main worktree in step 3 only if it is clean.

3. **Update the main worktree** (only when `git status --porcelain` is empty and no operation is in progress):

   ```bash
   git switch <default>
   git branch -D <branch>                 # skip if already deleted in step 2
   git fetch --prune <remote>
   git merge --ff-only <remote>/<default>
   ```

   If switching or fast-forwarding is blocked (uncommitted changes or local-only commits on `<default>`), stop and report the blocker. Never run `git reset --hard <remote>/<default>` without explicit user confirmation.

4. Leave unrelated branches and other worktrees untouched; list any that look stale instead of deleting them.
5. Verify with `git worktree list` and `git status --short --branch`, report the result (including any incomplete cleanup), and note if the remote branch was not deleted automatically.
6. **Suggest next steps:** check the repository's plan, backlog or conversation context and suggest what to tackle next.

## Guardrails

- Never use `--force` with `git worktree remove`, `git push` or `git checkout`, and never run `git stash`, `git clean` or `git reset --hard` on changes you did not make.
- Never start new work on a branch that was not freshly cut from an up-to-date `<remote>/<default>`.
- Never delete a branch you did not create for this change, or one whose PR is not merged.
- Always report any linked worktree you create (with its path) and remove it after the merge unless the user asks to keep it.
