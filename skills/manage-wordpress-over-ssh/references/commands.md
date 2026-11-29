# WP-CLI command cookbook

Run each from the WordPress folder: `ssh -o BatchMode=yes <alias> 'cd <wp-path> && <command>'`. Verified on WP-CLI 2.12 on DreamHost shared hosting; `wp doctor` and `wp find` come from DreamHost's installed packages and may be absent elsewhere.

## Audit

All read-only. Set `P` to the WordPress folder once, then send the block to the host on standard input: put it in a local file and run `ssh -o BatchMode=yes <alias> bash -s < file`, or use a quoted heredoc (`ssh <alias> bash -s <<'EOF'` … `EOF`). Don't paste it inside a single-quoted `ssh <alias> '...'` argument: the block contains single quotes, which would end the string early. Nothing below assumes a folder other than `P`.

```bash
P=<wp-path>; cd "$P" || exit 1

# Core
wp core version
wp core check-update
wp core verify-checksums
wp option get siteurl; wp option get blog_public   # blog_public 0 blocks search engines
wp core is-installed --network && echo multisite || echo single
wp maintenance-mode status

# Extensions (the plugin list also shows must-use and drop-in files)
wp plugin list --fields=name,status,version,update,update_version
wp theme list --fields=name,status,version,update,update_version
wp plugin verify-checksums --all           # official plugins only

# Health
wp doctor check --all --format=table       # if the doctor package exists
wp cron event list --fields=hook,next_run_relative --format=table | head -15
wp config get WP_DEBUG || true             # blank means defined falsy; an error means undefined
wp db prefix
echo "db MB: $(wp db size --size_format=MB)"
wp db size --tables --size_format=MB --format=table | head -8

# Content and people (counts and logins, no emails)
for t in post page attachment; do echo "$t: $(wp post list --post_type=$t --post_status=any --format=count)"; done
for s in draft pending future; do echo "$s: $(wp post list --post_status=$s --format=count)"; done
for r in $(wp role list --field=role); do echo "$r: $(wp user list --role=$r --format=count)"; done
wp user list --role=administrator --fields=ID,user_login,user_registered --format=table

# Host
php -v | head -1
wp cli check-update
du -sh "$P" ~/backup 2>/dev/null
ls -lt ~/backup 2>/dev/null | head -5      # age of the newest backup
find "$P/wp-content/uploads" -name '*.php'
```

How to read it:

- `df -h ~` reports the whole shared filesystem, not your quota, so a high percentage is not meaningful by itself. Use `du` for your own footprint.
- Backups in `~/backup` may be host-made archives. Report the date of the newest one and whether a recent database export exists.
- List drafts by ID with `--fields=ID,post_status` when titles are long.
- Report the administrator logins and ask the user to confirm each; do not judge them.

## Backup

```bash
umask 077           # a dump holds password hashes: readable by you only
mkdir -p ~/backup   # outside the web root; WP-CLI does not create the folder
wp db export ~/backup/<site>-$(date +%Y%m%d-%H%M)-<reason>.sql
tar czf ~/backup/<site>-$(date +%Y%m%d-%H%M)-files.tgz -C <parent-of-wp-path> <wp-folder>   # only for file changes
ls -lh ~/backup | tail -3
```

Restore is `wp db import <file>` and needs its own approval. Name the file in the report.

## Writes (each needs an explicit yes)

| Task                            | Command                                                                              | Safer form                                                           |
| ------------------------------- | ------------------------------------------------------------------------------------ | -------------------------------------------------------------------- |
| Update one plugin               | `wp plugin update <slug>` (never `--all`)                                            | `--dry-run` first; read the changelog                                |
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

## Search-replace notes

- Ask first whether it is a domain move (also `siteurl` and `home`) or only links in content.
- Cover the variants with separate dry runs: `http://old`, `https://old`, protocol-less `//old`, and JSON-escaped `http:\/\/old` (block editors and page builders store it that way).
- Name tables or columns when you can (`--include-columns=post_content`, `--tables=<prefix>posts`). On multisite add `--network`; for tables outside the prefix add `--all-tables-with-prefix`.
- Big databases can hit the shared host's time and memory limits: run one table at a time, and tell the user it may be slow.
- Verify with the same dry run (expect 0 replacements), then load a few pages.
