#!/bin/sh
case "$1" in
  start)
    if [ -r /etc/network/interfaces ]; then
      /usr/bin/busybox ifup -a 2>/dev/null || true
    fi
    ;;
  stop)
    if [ -r /etc/network/interfaces ]; then
      /usr/bin/busybox ifdown -a 2>/dev/null || true
    fi
    ;;
esac
exit 0
