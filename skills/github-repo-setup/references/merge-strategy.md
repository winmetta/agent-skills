# Merge strategy: squash, merge commit or rebase

Read this when the user asks which merge method to allow, or when the audit finds more than one enabled. Present the trade-offs and let the user choose; none of the three is wrong.

Sources: GitHub Docs [Configuring commit squashing](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/configuring-commit-squashing-for-pull-requests) (settings and default messages, checked 2026-12-06). The pros and cons below are common practitioner views, not documented guarantees: see for example the [Hacker News discussion](https://news.ycombinator.com/item?id=38800454) and [Mitchell Hashimoto's note](https://hachyderm.io/@mitchellh/111507535196875805). Treat them as opinion.

## The three options

| | Squash and merge | Merge commit | Rebase and merge |
| --- | --- | --- | --- |
| History | One commit per PR | Every commit plus a merge commit | Every commit, linear |
| Commit text | PR title and description (configurable) | Each author's own messages | Each author's own messages |
| Revert a PR | One `git revert` | `git revert -m 1 <merge>` | One revert per commit |
| Intermediate commits | Lost from the default branch (kept on the PR) | Kept | Kept |

## Squash and merge

Pros:

- The default branch reads as a list of changes, one per PR, each with a PR number and discussion.
- Messy "fix typo", "wip" commits never reach the default branch, so contributors do not need to tidy history.
- With Conventional Commits, only the PR title has to follow the format, so one CI check covers it.
- Reverting a whole change is one commit.
- `git bisect` lands on a complete, reviewed change, not a half-finished step.

Cons:

- A large PR becomes one large commit, which is harder to bisect, blame or review later.
- The intermediate commits and their messages are gone from the default branch.
- Stacked PRs (one branch built on another) conflict after the first is squashed, because the later branch's base no longer matches. The fix is to rebase the child branch onto the default branch each time.
- Co-author credit survives only if the squash message keeps the `Co-authored-by` lines. GitHub's docs do not say how it treats them, so check a sample merge.
- The squash message quality depends on the PR title and description.

## Merge commit

Pros: keeps every commit and its author, and the real branch shape. `git log --first-parent` shows the same one-line-per-PR view as squash. Good for long-running branches and for histories where each commit is carefully written.

Cons: noisier `git log` and graph, and "wip" commits stay forever unless contributors clean up first.

## Rebase and merge

Pros: a straight line of the original commits, no merge commits.

Cons: it rewrites the commits (new hashes), so signatures and references to the original commits break, and a PR with messy commits lands them all unchanged. Needs contributors who write clean commits.

## Settings that go with the choice

- `allow_squash_merge`, `allow_merge_commit`, `allow_rebase_merge`: turn off the ones the user does not want, so nobody clicks the wrong button.
- `squash_merge_commit_title` and `squash_merge_commit_message`: `PR_TITLE` plus `PR_BODY` makes the commit the reviewed PR text. The GitHub default for a one-commit PR is that commit's message, and for several commits the PR title plus a list of commit messages. The ruleset `pull_request` rule also takes `allowed_merge_methods`, which restricts the buttons on that branch.
- `delete_branch_on_merge`: tidy after merge.

## A way to choose

- Small repo, mostly one maintainer, short-lived branches, readable log wanted: squash only.
- Many authors who write careful commits, or long-lived branches: merge commits, read with `--first-parent`.
- Team that already rebases routinely and signs commits is not affected by rewriting: rebase.
- Mixed: allow squash and merge commit, and let the PR author pick. This costs predictability, so say so.

Say which of these facts are documented (the settings) and which are opinion (the pros and cons).
