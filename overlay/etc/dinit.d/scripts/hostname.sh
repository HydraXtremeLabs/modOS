#!/bin/sh
if [ -r /etc/hostname ]; then
  read -r h < /etc/hostname || h=modos
else
  h=modos
fi
exec /usr/bin/hostname "${h:-modos}"
