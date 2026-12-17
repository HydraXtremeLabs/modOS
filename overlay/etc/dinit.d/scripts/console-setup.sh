#!/bin/sh
/usr/bin/busybox kbd_mode -u 2>/dev/null || true
printf "\033%%G" >/dev/console 2>/dev/null || true
if [ -r /etc/keymap.kmap ]; then
  /usr/bin/busybox loadkmap < /etc/keymap.kmap 2>/dev/null || true
fi
exit 0
