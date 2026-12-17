#!/bin/sh
case "$1" in
  start)
    /usr/bin/mount -a -t nfs,nfs4,cifs,smbfs 2>/dev/null || true
    ;;
  stop)
    /usr/bin/umount -a -t nfs,nfs4,cifs,smbfs 2>/dev/null || true
    ;;
esac
