#!/bin/sh
mkdir -p /run /run/user /var/log /var/tmp
chmod 1777 /tmp /var/tmp /run/user
/usr/bin/busybox find /tmp -mindepth 1 -maxdepth 1 ! -name ".X11-unix" ! -name ".ICE-unix" -exec rm -rf {} + 2>/dev/null || true
: > /run/utmp
chmod 0664 /run/utmp
touch /var/log/wtmp /var/log/btmp
chmod 0664 /var/log/wtmp
chmod 0600 /var/log/btmp
/usr/bin/dmesg > /var/log/dmesg 2>/dev/null || true
exit 0
