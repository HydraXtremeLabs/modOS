# modOS 0.1 Xtreme

**modOS** is an independent x86_64 Linux distribution built on top of a custom Multi-Lib Linux From Scratch (`6.12.3-ModOS-Xtreme`) base, powered by **dinit**, **seatd**, **PipeWire**, the native **`mod`** package manager, **Calamares** (monochrome Dark Aero theme), and the **RediWM** Wayland compositor (`wlroots-0.20` + `Xwayland`).

## Architecture & Key Components

- **Kernel**: `6.12.3-ModOS-Xtreme` (`x86_64`, matching kernel headers + `Module.symvers` staged for out-of-tree DKMS builds)
- **GPU / Graphics Stack**:
  - NVIDIA Open Kernel Modules `620.85.02` (`nvidia`, `nvidia_modeset`, `nvidia_uvm`, `nvidia_drm` with `modeset=1 fbdev=1`) built cleanly against `6.12.3-ModOS-Xtreme` (`1344`-byte `struct module` ABI)
  - Mesa DRI / Vulkan (`amdgpu`, `intel`, `radeon`) + 32-bit multilib support
- **Init & Service Supervision**: `dinit` + `udev` (`udev-trigger` ordered before `seatd` and `agetty-tty1`) + `dbus` + `NetworkManager` + `bluetoothd` + `chronyd` + `polkitd` + `zram`
- **Desktop Session**: `rediwm` + `Xwayland` + `foot` terminal + `swaybg` + `PipeWire` / `WirePlumber`
  - Auto-launched on non-root `/dev/tty1` logins on installed systems via `start-rediwm`, with safe atomic KMS/DRM modifier handling, automatic hardware vs. VM fallback detection, `$HOME/.local/share/rediwm.log` diagnostics, and clean return to the shell on exit.
- **Package Manager**: [`mod`](src/mod.c) (native C frontend, `/var/db/mod`, `/var/cache/mod`, `/etc/mod.d`)
- **Installer**: Calamares (`Qt6`, custom Dark Aero theme, `dinit` cleanup/target `dracut` & NVIDIA hardware-detection hooks)

## Repository Layout

- `src/mod.c` — Native C frontend for the `mod` package manager
- `overlay/` — modOS system configuration, `dinit` service units & scripts, `udev` device rules, `start-rediwm` & Calamares helper scripts, `/etc/skel` desktop presets, Calamares branding/modules, GRUB & Dracut configs
- `iso/boot/grub/grub.cfg` — Live ISO GRUB boot configuration (blacklisting NVIDIA on live boot so `simpledrm` + `cage` launch Calamares safely)
- `assets/` — Hexagonal emblem PNGs and Dark Aero wallpapers
- `docs/STATUS.md` — Detailed phase-by-phase build log

## Download & Installation (`v0.1`)

1. Download `modOS-0.1-x86_64.iso.partaa`, `modOS-0.1-x86_64.iso.partab`, and `SHA256SUMS` from the release assets.
2. Reassemble and verify the ISO:
   ```sh
   cat modOS-0.1-x86_64.iso.part* > modOS-0.1-x86_64.iso
   sha256sum -c SHA256SUMS
   ```
   Expected ISO SHA-256: `43d864a4f3ef4c0560480b7de9f44dfa5a7d4566a14e44b26a6755e54eb28bd4`
3. Write `modOS-0.1-x86_64.iso` to a USB drive (`dd` or Ventoy) and boot in UEFI or BIOS mode.
4. At the live shell (`legion`, password `modos`), run:
   ```sh
   mod-installer
   ```
5. Complete the Calamares wizard, reboot, and log in as your created user on `tty1` to start RediWM automatically.
