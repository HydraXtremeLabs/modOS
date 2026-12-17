#!/bin/sh
if grep -qE " / (overlay|tmpfs) " /proc/mounts 2>/dev/null; then
  sync
  exit 0
fi
case "$1" in
  start) exec /usr/bin/mount -o remount,rw / ;;
  stop) sync; exec /usr/bin/mount -o remount,ro / ;;
esac
