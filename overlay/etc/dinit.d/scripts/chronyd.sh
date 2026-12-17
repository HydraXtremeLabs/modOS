#!/bin/sh
install -d -m 750 -o chrony -g chrony /run/chrony
install -d -m 750 -o chrony -g chrony /var/lib/chrony
exec /usr/bin/chronyd -n -u chrony
