#!/bin/sh
if [ ! -e /dev/rtc ] && [ ! -e /dev/rtc0 ]; then
  exit 0
fi
case "$1" in
  start) /usr/bin/hwclock --hctosys --utc || true ;;
  stop) /usr/bin/hwclock --systohc --utc || true ;;
esac
exit 0
