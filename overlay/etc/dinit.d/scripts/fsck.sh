#!/bin/sh
if grep -qE " / (overlay|tmpfs) " /proc/mounts 2>/dev/null; then
  exit 0
fi
/usr/bin/fsck -A -T -a -M
rc=$?
if [ "$rc" -le 1 ]; then
  exit 0
fi
echo "fsck returned status $rc" >&2
if [ "$rc" -lt 4 ]; then
  exit 0
fi
exit "$rc"
