# WP-CLI command cookbook

Run each from the WordPress folder: `ssh -o BatchMode=yes <alias> 'cd <wp-path> && <command>'`. Verified on WP-CLI 2.12 on DreamHost shared hosting; `wp doctor` and `wp find` come from DreamHost's installed packages and may be absent elsewhere.

## Audit

All read-only.

```bash
# Core
wp core version
wp core check-update
wp core verify-checksums
wp option get siteurl; wp option get home; wp option get blogname
wp option get blog_public                  # 0 means search engines are blocked
wp core is-installed --network && echo multisite || echo single
wp maintenance-mode status

# Extensions
wp plugin list --fields=name,status,version,update
wp plugin list --status=must-use --fields=name,version
wp theme list --fields=name,status,version,update
wp plugin verify-checksums --all           # official plugins only

# Health
wp doctor check --all --format=table       # if the doctor package exists
wp cron event list --fields=hook,next_run_relative --format=table
wp config get WP_DEBUG                     # prints only that constant
wp db prefix
wp db size --size_format=MB
wp db size --tables --size_format=MB --format=table

# Content and people (counts, not personal data)
for t in post page attachment; do echo "$t: $(wp post list --post_type=$t --post_status=any --format=count)"; done
wp post list --post_status=draft,pending,future --fields=ID,post_title,post_status --format=table
for r in $(wp role list --field=role); do echo "$r: $(wp user list --role=$r --format=count)"; done

# Host
php -v | head -1
df -h ~ | tail -1
du -sh <wp-path> ~/backup 2>/dev/null
find <wp-path>/wp-content/uploads -name '*.php'
```

## Backup

```bash
mkdir -p ~/backup   # WP-CLI does not create the folder
wp db export ~/backup/<site>-$(date +%Y%m%d-%H%M)-<reason>.sql
ls -lh ~/backup | tail -3
```

Restore is `wp db import <file>` and needs its own approval. Name the file in the report.

## Writes (each needs an explicit yes)

| Task                            | Command                                                                              | Safer form                                                           |
| ------------------------------- | ------------------------------------------------------------------------------------ | -------------------------------------------------------------------- |
| Update one plugin               | `wp plugin update <slug>`                                                            | `--dry-run` first; read the changelog                                |
| Update a theme                  | `wp theme update <slug>`                                                             | `--dry-run` first; back up if it is a customised child theme         |
| Update core                     | `wp core update`                                                                     | Minor releases: `wp core update --minor`; back up DB and files first |
| Change an option                | `wp option update <key> <value>`                                                     | `wp option get <key>` first and report the old value                 |
| Create a draft                  | `wp post create --post_status=draft --post_title='…' --post_content='…' --porcelain` | Never `--post_status=publish` without being asked                    |
| Replace text                    | `wp search-replace '<old>' '<new>' --skip-columns=guid`                              | `--dry-run` first, then the same command without it                  |
| Flush caches                    | `wp cache flush`; `wp rewrite flush`                                                 | Only when the change needs it                                        |
| Maintenance mode                | `wp maintenance-mode activate` / `deactivate`                                        | Always deactivate afterwards and verify                              |
| Deactivate a plugin to diagnose | `wp plugin deactivate <slug>`                                                        | Reactivate afterwards; say it was done                               |

## Verify

```bash
wp core verify-checksums
wp plugin list --fields=name,status,version,update
curl -sI <site-url> | head -1
```
