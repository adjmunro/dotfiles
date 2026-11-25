#!/bin/sh
# Standard setup for a Linux box on the tailnet. See Tailnet.md for the why.
# Run as root on the box (Debian or Arch), from the Mac:
#   ssh HOST 'sudo sh -s' < _docs/tailnet-node.sh
# Safe to re-run.
set -eu
ADMIN=adjmunro
CLAUDE_PUB='ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPuMW1jPVA+MtP4h6cMVF5NPNCVbrQslWJBU07YsCUks Claude'

# 1. Packages: ACL tools, SMART disk tools, and libgcrypt (journal sealing needs it).
if command -v apt-get >/dev/null; then
	DEBIAN_FRONTEND=noninteractive apt-get install -y -qq acl smartmontools libgcrypt20 >/dev/null
elif command -v pacman >/dev/null; then
	pacman -S --needed --noconfirm --quiet acl smartmontools >/dev/null 2>&1
fi

# 2. Accounts: an `agents` group for every agent, and Claude's own login.
getent group agents >/dev/null || groupadd agents
id claude >/dev/null 2>&1 || useradd -m -s /bin/bash -c 'Claude (agent)' claude
usermod -aG agents claude
passwd -l claude >/dev/null # key login only
install -d -m 700 -o claude -g claude /home/claude/.ssh
printf '%s\n' "$CLAUDE_PUB" >/home/claude/.ssh/authorized_keys
chown claude:claude /home/claude/.ssh/authorized_keys
chmod 600 /home/claude/.ssh/authorized_keys
printf '[user]\n\tname = Claude\n\temail = noreply@anthropic.com\n' >/home/claude/.gitconfig
chown claude:claude /home/claude/.gitconfig

# 3. sudo: no password for the admin and Claude only; record every session.
write_sudoers() { # name, content
	printf '%s\n' "$2" >"/etc/sudoers.d/$1.tmp"
	visudo -cqf "/etc/sudoers.d/$1.tmp"
	chmod 440 "/etc/sudoers.d/$1.tmp"
	mv "/etc/sudoers.d/$1.tmp" "/etc/sudoers.d/$1"
}
write_sudoers "$ADMIN" "$ADMIN ALL=(ALL) NOPASSWD: ALL"
write_sudoers claude "# Only Claude gets sudo; other agents get none.
claude ALL=(ALL) NOPASSWD: ALL"
write_sudoers logging "# Record sudo output for everyone, and Claude's input too. Replay with sudoreplay.
Defaults log_output
Defaults:claude log_input"
rm -f /etc/sudoers.d/90-nopasswd # earlier name for the admin file
visudo -cq

# 4. Shared files: agents can look in these roots, and read and write the
# visible folders inside them. Never let them write anything the admin's shell
# or git reads (dotfiles), or they could act as the admin, who has sudo.
SHARE_ROOTS="/home/$ADMIN /data"
SKIP="SteamLibrary"
READ_ONLY="/data/repos/dotfiles"
for root in $SHARE_ROOTS; do
	[ -d "$root" ] || continue
	setfacl -m g:agents:r-x "$root"
	for d in "$root"/*/; do
		[ -d "$d" ] || continue
		case " $SKIP " in *" $(basename "$d") "*) continue ;; esac
		setfacl -R -m g:agents:rwX,d:g:agents:rwX,d:u:"$ADMIN":rwX "$d"
	done
done
for d in $READ_ONLY; do
	[ -d "$d" ] && setfacl -R -m g:agents:r-X,d:g:agents:r-X "$d"
done

# 5. Journal: keep it across reboots and seal it (keys: see Tailnet.md).
mkdir -p /etc/systemd/journald.conf.d
printf '[Journal]\nStorage=persistent\nSeal=yes\n' >/etc/systemd/journald.conf.d/audit.conf
systemctl restart systemd-journald

# 6. SSH: keys only, no root login. sshd keeps the first value it reads, so
# a low number makes these win over the distro's own drop-ins.
rm -f /etc/ssh/sshd_config.d/90-key-only.conf /etc/ssh/sshd_config.d/10-hardening.conf.bak
printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin no\n' \
	>/etc/ssh/sshd_config.d/10-hardening.conf
sshd -t
systemctl reload ssh 2>/dev/null || systemctl reload sshd

echo "$(hostname): tailnet-node setup OK"
