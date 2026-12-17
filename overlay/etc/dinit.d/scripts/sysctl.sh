#!/bin/sh
[ -r /etc/sysctl.conf ] && /usr/bin/busybox sysctl -p /etc/sysctl.conf || true
for f in /etc/sysctl.d/*.conf; do
  [ -r "$f" ] && /usr/bin/busybox sysctl -p "$f" || true
done
exit 0
