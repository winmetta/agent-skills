---
name: manage-wordpress-over-ssh
description: "Manage a WordPress site on shared hosting (DreamHost or similar) over SSH with WP-CLI: inspect, health-check, back up, update plugins/themes/core, edit content, run search-replace, and edit the site's .htaccess (for example a domain redirect) on the same host. Use when asked to check, audit, update, back up, fix or change a WordPress site reachable with an SSH host alias, to redirect a domain or subdomain hosted there, or to set up SSH and WP-CLI access, even if the user only says WordPress, wp-cli, .htaccess or DreamHost."
---

# Manage WordPress over SSH

Run WP-CLI on the shared host through `ssh <alias>`. This needs no REST API, no Application Passwords and no plugin on the site, which matters because security plugins and hosts often block those. Nothing here is specific to one site or one organization.

## Prerequisites

Check these first, read-only, and tell the user which one is missing instead of working around it:

1. **An SSH host alias** in `~/.ssh/config` (`Host`, `Hostname`, `User`) that logs in with a key and no password prompt. Test with `ssh -o BatchMode=yes -o ConnectTimeout=15 <alias> 'echo ok; wp --version; php -v | head -1'`, which also covers prerequisites 2 and 4. If it fails, tell the user to:
   - enable the SSH toggle for the site's user in the host panel (a shell user can't be created from inside SSH);
   - create a key and install it, then add the alias to `~/.ssh/config`.

   The user runs `ssh-copy-id` themselves because it asks for the account password; never ask for or type their password or private key. Steps and failure diagnosis (wrong key offered, key not on the host, wrong `User`) are in [references/ssh-setup.md](references/ssh-setup.md): read it when the test fails. Several sites on one host usually share a `Hostname` and differ by `User`, so the alias picks the site.

2. **WP-CLI on the host.** `ssh <alias> 'wp --version'`. DreamHost installs it on shared servers. If it is missing, ask the user before installing anything; a per-user install is a `wp-cli.phar` in `~/bin`.
3. **The WordPress path.** Don't guess. Run `ssh <alias> 'wp find ~ --max_depth=3 --field=wp_path'` (on hosts without `wp find`, `ls ~` and look for `wp-config.php`). A home folder often has several installs: the live one, `_orig` copies, backups, staging. Check each candidate with `cd <path> && wp option get siteurl` (an error, a missing `wp-config.php` or a different table prefix means it is not the live site). Match the URL to the site you were asked about, ignoring `http`/`https` and `www`, and ask the user if two match.
4. **PHP version.** `ssh <alias> 'php -v | head -1'` can differ from the version the web server uses. If WP-CLI warns about PHP, set `export WP_CLI_PHP=/usr/local/phpNN/bin/php` in the remote `~/.bash_profile` (ask first).

## Running commands

- One call per task: `ssh -o BatchMode=yes <alias> 'cd <wp-path> && wp <command>'`. Use single quotes outside so the remote shell, not yours, expands `$` and backticks. Escape inner quotes in `wp eval`.
- The login banner prints on every connection. Filter it (`| grep -v -i welcome`) or ignore it; don't parse it.
- Keep `--format=table|json|count|csv` and `--fields=` on listings so output stays small. Do not print `wp config list`, `wp db export` to the terminal, user emails or hashes, or `wp option get` of keys and salts.
- WP-CLI loads the site's plugins, so a broken plugin can break the command. Retry with `--skip-plugins --skip-themes` to diagnose.
- Don't run `wp shell`, `wp server` or anything interactive.
- If the user's or the project's rules require confirmation before any SSH command, even a read-only one, ask once and name the audit commands you will run; then run only those until a change is approved.

## Workflow

1. **Audit (read-only, no approval needed).** Run the commands in [references/commands.md](references/commands.md#audit): core version and checksums, plugins and themes with pending updates, `wp doctor check --all` (if the package is present), cron, DB size, disk use, user count by role, content counts, maintenance mode, and whether `WP_DEBUG` is off. Also report the age of the newest backup, the administrator logins (for the user to confirm) and leftover install folders. Report findings in a short table and flag, don't fix, what looks wrong.
2. **Before any write,** say what will change and what it affects, then wait for a clear yes. Treat a live site as production. A request that names a change ("publish post 123") is the yes for that change once you have shown the exact target and effect. It does not cover anything beyond it, and approval for one change does not cover the next.
3. **Back up first.** Dry runs and listings are not writes and come before the backup. Take one database backup before the first write of a session, and another if time passes or other changes land in between. Export the database to a file on the host, outside the web root and readable only by the user (a dump holds password hashes): `umask 077; mkdir -p ~/backup`, then `wp db export ~/backup/<site>-<date>-<reason>.sql` (WP-CLI won't create the folder). For file changes archive the affected folder (`tar czf ~/backup/<site>-<date>-files.tgz -C <parent> <folder>`) or confirm the host's own backup; for `.htaccess` copy the single file. Report the file name and size, and check that `du -sh ~` leaves room.
4. **Make the change** in the narrowest form: one plugin, one option, one post. For "update everything", never use `--all`: list each plugin with its version jump, get a yes per plugin or small batch, and update them one at a time, verifying the site between each. Prefer `--dry-run` where it exists (`search-replace`, `plugin update --dry-run`) and show the output.
5. **Verify afterwards:** the same read-only command that showed the problem, `wp core verify-checksums`, and `curl -sI <site-url>` for a 200 (run `curl` on your own machine, not over SSH; a firewall may answer 403 to it, so say so rather than calling it a failure). Flush caches only if the site uses a caching plugin (`wp cache flush`; for page caches use the plugin's own command).
6. **Report** what changed, the backup name and how to roll back.

## Guardrails

- **Content is not yours to rewrite.** Create posts and pages as `--post_status=draft`, never publish on your own, and never change wording of existing content unless the user gave the new text. Back up before bulk edits. When the user asks to publish a specific post, find it by ID (`wp post list --post_type=post,page --post_status=any --s='<title>' --fields=ID,post_title,post_status`), confirm the ID and title if more than one matches, then `wp post update <ID> --post_status=publish` and check the page loads.
- **Only read-only commands run without a yes; every other `wp` command is a write.** Read-only means the audit commands in the reference plus `list`, `get`, `count`, `status`, `check-update`, `verify-checksums`, `db prefix|tables|size`, `post list` and anything with `--dry-run`. A list of writes is never complete, so a command not named as read-only needs a yes. Examples: `core update`, `plugin|theme update|install|delete|activate|deactivate`, `option update`, `search-replace` without `--dry-run`, `db query` that writes, `db reset|drop|import|optimize|repair`, `user create|delete|update`, `user session destroy`, `post delete`, `post update` (including status changes), `eval`, `eval-file`, `cache flush`, `transient delete`, `rewrite flush`, `cron event run`, `language install`, `media regenerate`, `maintenance-mode activate`, and anything that deletes or overwrites files (`rm`, `mv`, writing a file).
- **Updates:** do one major component at a time, and update a plugin only after reading its changelog when it jumps a major version. Don't update everything in one command on a live site.
- **Secrets:** never put database passwords, salts or user passwords in chat, files or commits. If a command must create a user, have WP-CLI generate the password (`--porcelain` prints only the ID) and send the reset link by the user's own means.
- **Shared-host limits:** no root, limited CPU and memory. Avoid long-running jobs (big `search-replace`, `media regenerate`) without telling the user, and don't run them in a loop.
- **Don't touch** other users' home folders, the host panel, DNS, email or billing. Those are not WP-CLI tasks.
- **Security-flavoured findings** (PHP files in uploads, checksum failures, unknown admin users, base64 eval hits) are reported to the user as they are. Don't delete anything to "clean up" until they decide.

## Redirects and `.htaccess`

A request to redirect a domain or subdomain on the same host is a production change to one file. Read [references/htaccess-redirects.md](references/htaccess-redirects.md) first: it covers the backup, the rule, writing the file safely, the checks and the rollback, and a case where the certificate-renewal exception does not work.

## Gotchas

- `wp_is_application_passwords_available()` is false under WP-CLI unless the request looks like HTTPS, and plugins can disable the feature with a filter. So REST and Application-Password routes can fail on a healthy site; WP-CLI over SSH is the dependable route.
- `wp doctor`'s `php-in-upload` warning is often a harmless `index.php` placeholder: list the files (`find wp-content/uploads -name '*.php'`) before judging.
- Table prefix is not `wp_` everywhere. `wp db prefix` reports it; use `wp db tables` rather than hard-coded names.
- For multisite, add `--url=<site>` to every command.
- Search-replace on serialized data must go through `wp search-replace`, never raw SQL or `sed`. Add `--skip-columns=guid`.
- A host-side `wp` can be an old wrapper. Check `wp cli version` and `wp cli check-update` before relying on newer flags.

## References

- [references/commands.md](references/commands.md): copy-paste read-only audit commands, and the write commands with their safer flags. Read it when running an audit or planning a change.
- [references/ssh-setup.md](references/ssh-setup.md): creating the key, the alias, and diagnosing a failed login. Read it when the SSH test fails.
- [references/htaccess-redirects.md](references/htaccess-redirects.md): redirecting a domain with `.htaccess`. Read it before any `.htaccess` change.
