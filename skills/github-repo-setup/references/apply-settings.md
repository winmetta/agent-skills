# Applying repository settings (reference commands)

These change a live repository. Show them to the user, and run one only after a clear yes for
that command. Replace OWNER/NAME, and `<skill-dir>` with this skill's folder (it holds `assets/` and
`scripts/`). Read the setting back afterwards with `bash <skill-dir>/scripts/audit.sh OWNER/NAME`.

```bash
# Squash merge only, delete the branch after merge, squash commit = PR title + PR description
gh api -X PATCH repos/OWNER/NAME -F allow_merge_commit=false -F allow_rebase_merge=false -F delete_branch_on_merge=true -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY

# Secret scanning and push protection (public repos have them; private repos need the paid add-on)
gh api -X PATCH repos/OWNER/NAME -f 'security_and_analysis[secret_scanning][status]=enabled' -f 'security_and_analysis[secret_scanning_push_protection][status]=enabled'

# Branch ruleset from assets/ruleset.json (add the `checks` CI job first; edit bypass_actors first)
gh api -X POST repos/OWNER/NAME/rulesets --input <skill-dir>/assets/ruleset.json
```

`<skill-dir>/assets/ruleset.json` has no bypass actors. To let repository admins skip the rules, add
`{"actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "always"}` to `bypass_actors`
(pros and cons in [checklist.md](checklist.md), check id `bypass`). Its required check pins
`integration_id` 15368 (the GitHub Actions app); remove the `integration_id` key to accept a check from any source.
