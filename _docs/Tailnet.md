# Tailnet Linux Boxes

Every Linux box on the tailnet (abra, magikarp, snorlax) is set up the same way. [tailnet-node.sh](tailnet-node.sh) does step 3, and is safe to re-run.

## New box

| # | Do | Why |
|---|----|-----|
| 1 | Install the OS. Install Tailscale and run `sudo tailscale up`. In the Tailscale admin console, **disable key expiry** for the box. | Otherwise the box drops off the tailnet when its key expires (every 180 days). |
| 2 | In 1Password, add `ssh://adjmunro@<host>` to the **Tailnet** key item and `ssh://claude@<host>` to the **Claude** item. In `dot-ssh/config`, add the host to the `Host` and `Match user claude` lines. | One key per identity (you, Claude), not per box. Private keys stay in 1Password, and each login needs Touch ID. MagicDNS names only, never IPs. |
| 3 | From your terminal (asks for the box's password, then sudo's, once):<br>`ssh-copy-id -f -i ~/.ssh/tailnet.pub <host>`<br>`scp _docs/tailnet-node.sh <host>:/tmp/ && ssh -t <host> 'sudo sh /tmp/tailnet-node.sh'` | Puts your key on the box, then applies the standard setup below. |
| 4 | Seal the journal and keep the verification key:<br>`key=$(ssh <host> 'sudo journalctl --setup-keys --quiet') && op item create --category Password --title "Journal verification key – <host>" "password=$key"; unset key` | Logs can't be edited without detection. The box only holds the sealing key, which changes every 15 minutes. |
| 5 | Check: `ssh claude@<host> 'sudo -n true'` works, and `ssh root@<host>` is refused. | |

## What the script sets

| Area | Setting | Why |
|---|---|---|
| Accounts | `claude` user (key login only) in an `agents` group. | Logs show who did what: you or Claude. Every agent gets its own account and key. |
| sudo | `/etc/sudoers.d/adjmunro` and `/etc/sudoers.d/claude`: no password. Other agents get no sudo. | You still type `sudo`, but not a password. Only Claude is trusted with root. |
| sudo logging | `/etc/sudoers.d/logging`: records every session's output, and Claude's input too. | Anything done as root can be replayed later: `sudo sudoreplay -l`, then `sudo sudoreplay <TSID>`. |
| Shared files | ACLs give `agents` read and write on visible folders in `~` and `/data`. Dotfiles stay off limits, and `/data/repos/dotfiles` is read-only. | One set of files, no second home. Writing your dotfiles would let an agent act as you, and you have sudo. |
| Journal | `/etc/systemd/journald.conf.d/audit.conf`: persistent and sealed. Debian needs `libgcrypt20` for sealing. | Logs survive reboots, and tampering shows up. |
| SSH | `/etc/ssh/sshd_config.d/10-hardening.conf`: keys only, no root login. | sshd keeps the first value it reads, so a low number wins over the distro's own files. |

## Tasks

- **Add another agent** (e.g. Codex): `sudo useradd -m -G agents codex`, then give it its own key. No sudoers file.
- **Share a new folder:** `sudo setfacl -R -m g:agents:rwX,d:g:agents:rwX,d:u:adjmunro:rwX <dir>`
- **Verify a journal:** copy the box's `/var/log/journal` to another box, then as a normal user run `journalctl -D <dir> --verify --verify-key=<key>`. Never verify on the box itself or through sudo, or the key ends up in that box's own logs.
