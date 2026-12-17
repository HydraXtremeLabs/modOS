#!/bin/sh
case "$1" in
  start)
    /usr/bin/mount -a -t noproc,nosysfs,nodevpts,nocifs,nonfs,nonfs4,nosmbfs
    ;;
  stop)
    sync
    /usr/bin/umount -a -r -t noproc,nosysfs,nodevtmpfs,nodevpts,ncgroup,ncgroup2 2>/dev/null || true
    ;;
esac
