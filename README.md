# modOS 0.1 Xtreme

**modOS** is an independent x86_64 Linux distribution built on top of a custom Multi-Lib Linux From Scratch (`6.12.3-ModOS-Xtreme`) base, powered by **dinit**, **seatd**, **PipeWire**, the native **`mod`** package manager, **Calamares** (monochrome Dark Aero theme), and the **RediWM** Wayland compositor (`wlroots-0.20` + `Xwayland`).

---

## Download & Installation (`v0.1`)

> **IMPORTANT — You MUST download ALL THREE files into the same folder before continuing:**
> - `modOS-0.1-x86_64.iso.partaa`
> - `modOS-0.1-x86_64.iso.partab`
> - `SHA256SUMS`
>
> *Why two parts?* GitHub Releases limits single uploaded files to 2 GiB, so the 2.6 GiB ModOS ISO is split into two `<2 GiB` parts.

### Step 1: Reassemble & Verify

Open a terminal inside the folder containing the three downloaded files:

#### Linux / macOS
```sh
cat modOS-0.1-x86_64.iso.part* > modOS-0.1-x86_64.iso
sha256sum -c SHA256SUMS
```
*(macOS users without `sha256sum` can run `shasum -a 256 modOS-0.1-x86_64.iso` and check the hash below.)*

#### Windows (Command Prompt / CMD)
```bat
copy /b modOS-0.1-x86_64.iso.partaa + modOS-0.1-x86_64.iso.partab modOS-0.1-x86_64.iso
certutil -hashfile modOS-0.1-x86_64.iso SHA256
```
Confirm the SHA-256 hash matches:
```text
43d864a4f3ef4c0560480b7de9f44dfa5a7d4566a14e44b26a6755e54eb28bd4
```

### Step 2: Flash to USB & Boot

- **From Windows:**
  - Recommended tools: **Rufus** (select **Write in DD Image mode** when prompted), **Ventoy**, or **BalenaEtcher**.
  - **Warning:** Flashing a USB drive erases all existing data on it — back up any important files first.
- **From Linux:**
  - **GUI:** Use **BalenaEtcher** or copy the reassembled ISO onto a **Ventoy** USB drive.
  - **CLI (`dd`):** First run `lsblk` to identify your USB drive (for example `/dev/sdb` — **triple-check `/dev/sdX`** so you do not overwrite an internal disk!), then run:
    ```sh
    sudo dd if=modOS-0.1-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync
    ```
- **UEFI/BIOS Note:** Disable **Secure Boot** in your UEFI/BIOS firmware settings if needed before booting the live USB.

### Step 3: Install ModOS

1. Boot from the USB drive (UEFI or BIOS).
2. The live session logs in automatically as `legion` (password `modos`; `root` password `modos`). Launch the installer:
   ```sh
   mod-installer
   ```
3. Complete the Calamares wizard (disk partitioning, user account, target initramfs, GPU drivers, and GRUB).
4. Reboot, select **modOS** in GRUB, and log in on `tty1` to start **RediWM** automatically.

---

## Architecture & Key Components

- **Kernel**: `6.12.3-ModOS-Xtreme` (`x86_64`, matching kernel headers + `Module.symvers` staged for out-of-tree DKMS builds)
- **GPU / Graphics Stack**:
  - NVIDIA Open Kernel Modules `620.85.02` (`nvidia`, `nvidia_modeset`, `nvidia_uvm`, `nvidia_drm` with `modeset=1 fbdev=1`) built cleanly against `6.12.3-ModOS-Xtreme` (`1344`-byte `struct module` ABI)
  - Mesa DRI / Vulkan (`amdgpu`, `intel`, `radeon`) + 32-bit multilib support
- **Hardware Tested**: NVIDIA RTX 5070 Ti (`620.85.02`), kernel `6.12.3-ModOS-Xtreme`, `dinit`, `seatd`, `rediwm` + `Xwayland`
- **Init & Service Supervision**: `dinit` + `udev` (`udev-trigger` ordered before `seatd` and `agetty-tty1`) + `dbus` + `NetworkManager` + `bluetoothd` + `chronyd` + `polkitd` + `zram`
- **Desktop Session**: `rediwm` + `Xwayland` + `foot` terminal + `swaybg` + `PipeWire` / `WirePlumber`
  - Auto-launched on non-root `/dev/tty1` logins on installed systems via `start-rediwm`, with atomic KMS/DRM modifier support, automatic hardware vs. VM fallback detection, `$HOME/.local/share/rediwm.log` diagnostics, and clean return to the shell on exit.
- **Package Manager**: [`mod`](src/mod.c) (native C frontend, `/var/db/mod`, `/var/cache/mod`, `/etc/mod.d`)
- **Installer**: Calamares (`Qt6`, custom Dark Aero theme, `dinit` cleanup/target `dracut` & NVIDIA hardware-detection hooks)

## Repository Layout

- `src/mod.c` — Native C frontend for the `mod` package manager
- `overlay/` — modOS system configuration, `dinit` service units & scripts, `udev` device rules, `start-rediwm` & Calamares helper scripts, `/etc/skel` desktop presets, Calamares branding/modules, GRUB & Dracut configs
- `iso/boot/grub/grub.cfg` — Live ISO GRUB boot configuration (blacklisting NVIDIA on live boot so `simpledrm` + `cage` launch Calamares safely)
- `assets/` — Hexagonal emblem PNGs and Dark Aero wallpapers
- `docs/STATUS.md` — Detailed phase-by-phase build log
