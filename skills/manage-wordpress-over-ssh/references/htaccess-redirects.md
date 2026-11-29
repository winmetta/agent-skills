# Redirect a domain with `.htaccess`

Read this before changing a `.htaccess` file on the host, for example to retire `old.example` and send visitors to `new.example`. It is a production change: show the exact file you will write, the effect, and wait for a clear yes. Examples use `old.example` and `new.example`.

## 1. Look first (read-only)

- Find the site's folder: on DreamHost it is `~/<domain>/`. Confirm with `ls -la ~/<domain>` and look for the existing `.htaccess`.
- Read it: `cat ~/<domain>/.htaccess`. Keep any rules that still matter (for example security headers) or say why they go.
- Note whether the folder is a git clone (`git -C ~/<domain> status -sb`). If `.htaccess` is tracked, your edit shows as a modified file there; don't commit on the host.
- Note how the certificate is renewed, and its dates: `echo | openssl s_client -connect old.example:443 -servername old.example 2>/dev/null | openssl x509 -noout -issuer -dates`.

## 2. Decide

- **Same path, or one target?** Keep the path when the old site's URLs map onto the new site's (`https://new.example/$1`). Send everything to one page when they don't.
- **301 or 302?** A 301 is permanent and browsers cache it for a long time, so a wrong target is slow to undo. Use 301 when the move is final, or start with 302 and switch after checking.
- **Query string:** a trailing `?` on the target drops it; leave it off to keep it.

## 3. Back up, then write

Both commands below run **on the host**, so send them with `ssh`. The first takes a backup named with the date and time, so every change gets its own and none is overwritten:

```bash
ssh -o BatchMode=yes <alias> 'mkdir -p ~/htaccess-backups
B=~/htaccess-backups/<domain>.htaccess.$(date +%F-%H%M)
[ -e "$B" ] && echo "backup exists: $B" || cp -p ~/<domain>/.htaccess "$B"'
```

The second writes the new file next to the old one and moves it into place, so there is never a half-written `.htaccess`. Use a **quoted** heredoc delimiter so `$1`, `\.` and `%{…}` reach the file unchanged:

```bash
ssh -o BatchMode=yes <alias> 'cat > ~/<domain>/.htaccess.new <<"EOF"
# old.example -> new.example. The old file is in ~/htaccess-backups/.
<IfModule mod_rewrite.c>
RewriteEngine On

# Let the host keep renewing the SSL certificate
RewriteRule ^\.well-known/acme-challenge/ - [L]

# Same path on the new site (301 = permanent)
RewriteRule ^(.*)$ https://new.example/$1 [R=301,L]
</IfModule>
EOF
mv ~/<domain>/.htaccess.new ~/<domain>/.htaccess'
```

For one target page, replace the last rule with `RewriteRule ^ https://new.example/some/page/? [R=301,L]`.

## 4. Verify

Run `curl` on your own machine. Check the root, a deep path, a URL with a query string, and the `http://` form:

```bash
for u in https://old.example/ https://old.example/a/b/?x=1 http://old.example/; do
  curl -s -o /dev/null -m 15 -w "$u -> %{http_code} %{redirect_url}\n" "$u"
done
```

Every line should show the expected status and target. If the old site still answers 200, the file is in the wrong folder or `mod_rewrite` is off.

## 5. Check certificate renewal

The `.well-known/acme-challenge/` exception is there so the host can renew the certificate while everything else redirects. It did **not** work on a host whose web root held a real `.well-known/acme-challenge/` folder: a test file there was still redirected, with a `RewriteRule … - [L]` and with a `RewriteCond` version alike, while a site with no such folder behaved. So:

- Test it: create a harmless file in that folder under a name you have not used before, `curl` it over `http://` and `https://`, then delete it (a 301 may be cached, so a repeated name can mislead). Say plainly if it is redirected.
- If it is, tell the user the certificate's expiry date (step 1) and that renewal may fail. Options are to remove the empty challenge folder or to ask the host's support how renewal works with a redirect. Re-check the certificate after the next renewal.

## Roll back

```bash
cp -p ~/htaccess-backups/<domain>.htaccess.<date-time> ~/<domain>/.htaccess
```

A 301 already cached in browsers goes away only when their cache expires or is cleared; tell the people who use the old address.
