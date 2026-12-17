#!/bin/sh
case "$1" in
  start)
    for s in /etc/local.d/*.start; do
      [ -x "$s" ] && "$s" || true
    done
    ;;
  stop)
    for s in /etc/local.d/*.stop; do
      [ -x "$s" ] && "$s" || true
    done
    ;;
esac
exit 0
