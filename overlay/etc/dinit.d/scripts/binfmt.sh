#!/bin/sh
if [ -d /proc/sys/fs/binfmt_misc ] && ! /usr/bin/mountpoint -q /proc/sys/fs/binfmt_misc; then
  /usr/bin/mount -t binfmt_misc -o nosuid,noexec,nodev binfmt_misc /proc/sys/fs/binfmt_misc 2>/dev/null || true
fi
exit 0
