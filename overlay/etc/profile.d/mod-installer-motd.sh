if [ "$(id -un 2>/dev/null)" = "legion" ] && [ "$(tty 2>/dev/null)" = "/dev/tty1" ]; then
  printf "\nRun command 'mod-installer' to start the installation process.\n\n"
fi
