# SSH access setup and diagnosis

Read this when `ssh -o BatchMode=yes -o ConnectTimeout=15 <alias> 'echo ok'` fails, or the user has no alias yet.

## Set up (the user runs the steps that ask for a password)

1. In the host panel, enable SSH for the site's user and choose a bash shell (DreamHost: _SFTP & SSH_ users). Nothing inside SSH can do this.
2. If there is no key: `ssh-keygen -t ed25519`.
3. Install it: `ssh-copy-id <alias>`, or append the public key to `~/.ssh/authorized_keys` on the host. `ssh-copy-id` prompts for the account password, so the user types it; never ask for or type a password or a private key.
4. Add the alias to `~/.ssh/config`:

   ```text
   Host example-site
     Hostname <server-name>
     User <site-user>
   ```

Several sites on one host usually share the `Hostname` and differ by `User`, so the alias picks the site.

## Diagnose a failed login

These are read-only and safe to run:

- `ssh -v -o BatchMode=yes -o ConnectTimeout=15 <alias> 'echo ok'` shows which keys are offered and why the server refused them.
- `ssh -G <alias>` prints the settings that apply to the alias, including `user`, `hostname` and `identityfile`.

Common causes:

- The wrong key is offered. Add `IdentityFile <path>` and `IdentitiesOnly yes` to the alias.
- The public key is not in the host's `~/.ssh/authorized_keys` yet.
- The `User` is wrong (a different site's user, or the account owner).
- SSH is not enabled for that user in the panel, or the shell type is not bash.
- A timeout or `Connection refused` is a network or hostname problem, not a key problem.
