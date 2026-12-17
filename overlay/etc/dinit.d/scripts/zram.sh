#!/bin/sh
case "$1" in
  start)
    modprobe -q zram 2>/dev/null || true
    if [ -e /sys/class/zram-control ] || [ -b /dev/zram0 ]; then
      /usr/bin/zramen make 2>/dev/null || true
    fi
    exit 0
    ;;
  stop)
    /usr/bin/zramen toss 2>/dev/null || true
    exit 0
    ;;
esac
exit 0
