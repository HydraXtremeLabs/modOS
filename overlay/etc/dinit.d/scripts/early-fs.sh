#!/bin/sh
set -e
case "$1" in
  procfs)
    /usr/bin/mountpoint -q /proc || /usr/bin/mount -t proc -o nosuid,noexec,nodev proc /proc
    ;;
  sysfs)
    /usr/bin/mountpoint -q /sys || /usr/bin/mount -t sysfs -o nosuid,noexec,nodev sysfs /sys
    if [ -d /sys/kernel/security ] && ! /usr/bin/mountpoint -q /sys/kernel/security; then
      /usr/bin/mount -t securityfs -o nosuid,noexec,nodev securityfs /sys/kernel/security 2>/dev/null || true
    fi
    if [ -d /sys/firmware/efi/efivars ] && ! /usr/bin/mountpoint -q /sys/firmware/efi/efivars; then
      /usr/bin/mount -t efivarfs -o nosuid,noexec,nodev efivarfs /sys/firmware/efi/efivars 2>/dev/null || true
    fi
    ;;
  devfs)
    if ! /usr/bin/mountpoint -q /dev; then
      /usr/bin/mount -t devtmpfs -o mode=0755,nosuid devtmpfs /dev
    fi
    mkdir -p /dev/pts /dev/shm
    /usr/bin/mountpoint -q /dev/pts || /usr/bin/mount -t devpts -o mode=0620,gid=5,nosuid,noexec devpts /dev/pts
    /usr/bin/mountpoint -q /dev/shm || /usr/bin/mount -t tmpfs -o mode=1777,nosuid,nodev tmpfs /dev/shm
    ln -snf /proc/self/fd /dev/fd
    ln -snf /proc/self/fd/0 /dev/stdin
    ln -snf /proc/self/fd/1 /dev/stdout
    ln -snf /proc/self/fd/2 /dev/stderr
    ;;
  cgroups)
    mkdir -p /sys/fs/cgroup
    if grep -qw cgroup2 /proc/filesystems; then
      /usr/bin/mountpoint -q /sys/fs/cgroup || /usr/bin/mount -t cgroup2 -o nsdelegate,nosuid,noexec,nodev cgroup2 /sys/fs/cgroup 2>/dev/null || \
        /usr/bin/mount -t cgroup2 -o nosuid,noexec,nodev cgroup2 /sys/fs/cgroup
    elif grep -qw cgroup /proc/filesystems; then
      /usr/bin/mountpoint -q /sys/fs/cgroup || /usr/bin/mount -t tmpfs -o mode=0755,nosuid,noexec,nodev cgroup_root /sys/fs/cgroup
    fi
    ;;
esac
