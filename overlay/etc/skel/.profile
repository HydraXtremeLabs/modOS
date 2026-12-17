# ~/.bash_profile for modOS
if [ -f "$HOME/.bashrc" ]; then
  . "$HOME/.bashrc"
fi

if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty 2>/dev/null)" = "/dev/tty1" ] && [ "$(id -u)" -ne 0 ] && [ ! -d /run/initramfs/live ] && [ ! -d /run/live/medium ]; then
  if [ -z "$XDG_RUNTIME_DIR" ]; then
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    mkdir -p -m 700 "$XDG_RUNTIME_DIR" 2>/dev/null || {
      export XDG_RUNTIME_DIR="/tmp/runtime-$(id -u)"
      mkdir -p -m 700 "$XDG_RUNTIME_DIR" 2>/dev/null || true
    }
  fi
  if [ -x /usr/local/bin/start-rediwm ]; then
    /usr/local/bin/start-rediwm || echo "RediWM exited (log: $HOME/.local/share/rediwm.log). Returning to shell."
  else
    rediwm || echo "RediWM exited. Returning to shell."
  fi
fi
