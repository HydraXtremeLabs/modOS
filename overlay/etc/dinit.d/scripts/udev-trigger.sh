#!/bin/sh
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
  /usr/bin/udevadm control --ping >/dev/null 2>&1 && break
  sleep 0.1
done
/usr/bin/udevadm trigger --action=add --type=subsystems 2>/dev/null || true
/usr/bin/udevadm trigger --action=add --type=devices 2>/dev/null || true
/usr/bin/udevadm trigger --action=change --subsystem-match=drm 2>/dev/null || true
/usr/bin/udevadm trigger --action=change --subsystem-match=input 2>/dev/null || true
/usr/bin/udevadm settle --timeout=15 2>/dev/null || true
exit 0
