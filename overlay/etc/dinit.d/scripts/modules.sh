#!/bin/sh
# 1. Load explicitly configured modules (respecting kernel modprobe.blacklist=...)
for f in /etc/modules /etc/modules-load.d/*.conf; do
  [ -r "$f" ] || continue
  while IFS= read -r line; do
    mod="${line%%#*}"
    mod="$(echo "$mod" | /usr/bin/busybox xargs)"
    [ -n "$mod" ] && /usr/bin/modprobe -qb "$mod" 2>/dev/null || true
  done < "$f"
done

# 2. Probe VirtIO bus modaliases (e.g., virtio_gpu)
for mf in /sys/bus/virtio/devices/*/modalias; do
  [ -r "$mf" ] || continue
  m="$(cat "$mf" 2>/dev/null || true)"
  [ -n "$m" ] && /usr/bin/modprobe -qb "$m" 2>/dev/null || true
done

# 3. Probe PCI display (0x03*) controllers
NV_BLACKLISTED=0
grep -q 'modprobe\.blacklist=nvidia' /proc/cmdline 2>/dev/null && NV_BLACKLISTED=1
for dev in /sys/bus/pci/devices/*; do
  [ -r "$dev/class" ] || continue
  cls="$(cat "$dev/class" 2>/dev/null || true)"
  case "$cls" in
    0x03*)
      vendor="$(cat "$dev/vendor" 2>/dev/null || true)"
      if [ "$NV_BLACKLISTED" -eq 1 ] && [ "$vendor" = "0x10de" ] && [ -e /dev/dri/card0 ]; then
        continue
      fi
      m="$(cat "$dev/modalias" 2>/dev/null || true)"
      [ -n "$m" ] && /usr/bin/modprobe -qb "$m" 2>/dev/null || true
      ;;
  esac
done

# 4. Fallback virtual/generic DRM probe if no /dev/dri/card* exists
HAS_DRM=0
for c in /dev/dri/card*; do
  [ -e "$c" ] && HAS_DRM=1 && break
done
if [ "$HAS_DRM" -eq 0 ]; then
  for mod in virtio_gpu bochs qxl vmwgfx cirrus vboxvideo simpledrm; do
    /usr/bin/modprobe -qb "$mod" 2>/dev/null || true
  done
fi

exit 0
