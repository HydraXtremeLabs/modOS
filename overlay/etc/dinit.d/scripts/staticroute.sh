#!/bin/sh
[ -r /etc/staticroute ] || exit 0
while IFS= read -r line; do
  r="${line%%#*}"
  r="$(echo "$r" | /usr/bin/busybox xargs)"
  [ -n "$r" ] && /usr/bin/busybox ip route add $r 2>/dev/null || true
done < /etc/staticroute
exit 0
