# modOS Build Status

## Phase 11 (Post-Login RTX 5070 Ti Hard Freeze Fix, `dinit` Boot Ordering, Safe `start-rediwm` Logging & ISO Rebuild)

- **Status**: Complete (both `/dev/nvme0n1p4` installed rootfs and `/dev/nvme0n1p3` `modos.img` / ISO updated, QEMU smoke test verified, all mounts unmounted; `/dev/sda1` Ventoy USB was not attached at completion)
- **Root Cause Diagnosed on `/dev/nvme0n1p4`**:
  - `nvidia-drm` `620.85.02` initialized cleanly on RTX 5070 Ti (`minor 1`, `fb0: nvidia-drmdrmfb`, `modeset=1`, `fbdev=1` matching working host `595.80` parameters).
  - `/usr/local/bin/start-rediwm` forced `WLR_DRM_NO_ATOMIC=1` and `WLR_DRM_NO_MODIFIERS=1`, causing `rediwm` (`wlroots-0.20`) to lock up during initial DRM modeset after opening `seat0` (`seatd.log`: `Opened client 1 on seat0`, `catalog-v3.bin` written), wedging `tty1` in `KD_GRAPHICS` mode.
  - `/etc/dinit.d/agetty-tty1` only depended on `loginready`, racing `udevd`, `udev-trigger`, `seatd`, and `dbus` (causing `[ OK ] udev-trigger` to print over `login:`), and `/etc/skel/.{bash_profile,profile}` used `exec /usr/local/bin/start-rediwm` without logging.
- **Fixes Applied to Both `/dev/nvme0n1p4` (UUID `cf77086d-ec74-4052-8745-20e654db8829`) and `/dev/nvme0n1p3` `modos.img`**:
  - **`dinit` & `udev` Ordering**: Updated `/etc/dinit.d/scripts/udev-trigger.sh` (`--action=add --type=subsystems`, `--action=add --type=devices`, `drm`/`input` change + `udevadm settle --timeout=15`), made `seatd` depend on `udev-trigger`, made `agetty-tty1` depend on `loginready`, `udev-trigger`, `seatd` (`waits-for = dbus`), made `agetty-tty2` depend on `udev-trigger`, and added `KERNEL=="nvidia*", GROUP="video", MODE="0666"` to `/etc/udev/rules.d/70-modos-devices.rules`. Kept `--autologin legion` on `modos.img` `agetty-tty1` (stripped during Calamares install by `shellprocess-modos-cleanup.conf`).
  - **Safe `start-rediwm` (`/usr/local/bin/start-rediwm`)**: Removed `WLR_DRM_NO_ATOMIC=1` and `WLR_DRM_NO_MODIFIERS=1` (explicitly unset alongside software flags on hardware GPUs), selected non-`simpledrm` hardware DRM devices via `WLR_DRM_DEVICES`, waited up to 3s for `/run/seatd.sock` and `/dev/dri/card*`, kept `WLR_RENDERER=gles2` + `WLR_NO_HARDWARE_CURSORS=1`, removed `set -e` and `exec` so failures run `stty sane` and return cleanly to the shell, and logged diagnostics + stdout/stderr to `$HOME/.local/share/rediwm.log` (symlinked at `/tmp/rediwm.log`).
  - **Safe Login Profile (`/etc/skel/.bash_profile`, `/etc/skel/.profile`, `/home/legion/.{bash_profile,profile}`)**: Replaced `exec /usr/local/bin/start-rediwm` with non-`exec` launch returning cleanly to the interactive shell on exit.
- **Verification & ISO Output**:
  - `sh -n` and `chroot ... /usr/bin/dinit-check -d /etc/dinit.d boot` (`No problems found.`) passed on both `/dev/nvme0n1p4` and `/mnt/modos-img`.
  - Repacked `~/modos-build/iso-staging/LiveOS/squashfs.img` (`2.5G` / `2529.83 Mbytes`, `zstd` level 15), verified patched files via `unsquashfs -cat`, rebuilt `/mnt/modos/modOS-0.1-x86_64.iso` (`2.6G`, Volume ID `MODOS_LIVE`), and verified `e2fsck -n` clean on `modos.img` (`ModOS: clean, 326110/3932160 files, 2333248/15728640 blocks`).
  - **SHA256**: `43d864a4f3ef4c0560480b7de9f44dfa5a7d4566a14e44b26a6755e54eb28bd4`
  - **QEMU Smoke Test (`~/modos-build/qemu-phase11-smoke2.log`)**: Booted `modOS-0.1-x86_64.iso` under `qemu-system-x86_64 -enable-kvm -cpu host`; verified `agetty-tty1`, `agetty-tty2`, `udev-trigger`, `udevd`, `seatd`, and `dbus` all `[+]`, `/run/seatd.sock` (`root:seat`), `/dev/dri/card0` (`root:video`), and `NO_NVIDIA_LOADED` (live ISO blacklist preserved).
  - **Ventoy Copy**: `/dev/sda1` was not attached (`NONE (0 active modos/ventoy mounts)` verified after cleanup).

## Phase 10 (Kernel ABI `struct module` Fix, Installed `/dev/nvme0n1p4` + Live ISO Sync, Venom Dual-Boot GRUB & QEMU Load Verification)

- **Status**: Complete (both `/dev/nvme0n1p4` installed rootfs and `/dev/nvme0n1p3` `modos.img` / ISO updated, live QEMU `nvidia_drm` ELF load verified, all `modos` mounts unmounted)
- **Root Cause & ABI Fix (`nvidia_drm: Exec format error`)**:
  - Previous DKMS builds used mismatched `#2` headers (`__this_module` size `1152` bytes), whereas the `#3` `/boot/vmlinuz-ModOS-Xtreme` kernel (`13939200` bytes) has `__this_module` size `1344` bytes.
  - Installed exact-match `#3` headers from `modos-rootfs/sources/linux-6.12.3/` (`Config diff lines: 0`) into `/usr/src/linux-headers-6.12.3-ModOS-Xtreme` on both `/dev/nvme0n1p4` and `modos.img`, removed `/lib/modules/6.18.68_1`, rebuilt `nvidia/620.85.02` via `dkms`, ran `depmod -a 6.12.3-ModOS-Xtreme`, and verified `__this_module` = `1344` bytes across all four `nvidia*.ko` modules (`vermagic: 6.12.3-ModOS-Xtreme SMP preempt mod_unload`).
- **Installed System (`/dev/nvme0n1p4`, UUID `d154aecc-f22e-470e-b561-dee78ed17210`)**:
  - Configured `/etc/modprobe.d/nvidia.conf` (`blacklist nouveau`, `options nouveau modeset=0`, `options nvidia_drm modeset=1 fbdev=1`) and `/etc/modules-load.d/nvidia.conf` (`nvidia`, `nvidia_modeset`, `nvidia_uvm`, `nvidia_drm`).
  - Regenerated `/boot/initramfs-ModOS-Xtreme.img` with `10-modos-target.conf` (omitting `dmsquash-live`/`pollcdrom`, including `nvidia*` and `nvidia.conf`).
  - Updated `/usr/local/bin/start-rediwm` (`WLR_NO_HARDWARE_CURSORS=1`, `WLR_DRM_NO_ATOMIC=1`, `WLR_DRM_NO_MODIFIERS=1`) and `foot.ini` (`[colors-dark]`) in `/etc/skel` and `/home/legion`.
  - Updated `/etc/default/grub` (`nvidia_drm.modeset=1 nvidia_drm.fbdev=1`, `GRUB_DISABLE_OS_PROBER=false`), added manual `menuentry "Venom Linux"` (`/dev/nvme0n1p2`, UUID `aa509d2b-8300-4940-afdd-d1c5aabf65d6`) to `/etc/grub.d/40_custom`, and regenerated `/boot/grub/grub.cfg`.
  - Verified `/usr/bin/dinit-check -d /etc/dinit.d boot` (`No problems found.`).
- **Live ISO & Build Image (`/dev/nvme0n1p3`)**:
  - Synced headers, DKMS `nvidia/620.85.02`, `modprobe.d`/`modules-load.d`/`dinit` `modules.sh` (`modprobe -qb`), `/etc/grub.d/41_venom_linux`, Calamares `modos-target-dracut-config` / `modos-configure-drivers`, `start-rediwm`, and `foot.ini` into `modos.img` (`e2fsck -n`: `ModOS: clean, 326108/3932160 files, 2333246/15728640 blocks`).
  - Repacked `LiveOS/squashfs.img` (`2.5G` / `2529.83 Mbytes`, `zstd` level 15) and rebuilt `/mnt/modos/modOS-0.1-x86_64.iso` (`2.6G`, Volume ID `MODOS_LIVE`).
  - **SHA256**: `067e2a81bdeec58dab8d4414a11646bd95b97161c97378d7af5ea49d6d20df5e`
- **QEMU Live ELF Load Verification (`~/modos-build/qemu-nvidia-load-smoke.log`)**:
  - Booted `modOS-0.1-x86_64.iso` under `qemu-system-x86_64 -enable-kvm -cpu host`, ran `modprobe -v nvidia; modprobe -v nvidia_modeset; modprobe -v nvidia_drm`.
  - Confirmed ELF loading succeeded with zero `Exec format error` or `Unknown symbol` errors (`nvidia: loading out-of-tree module taints kernel`, `NVRM: No NVIDIA GPU found.`, returning `No such device` only due to absent NVIDIA PCI hardware in QEMU).

## Phase 9 (NVIDIA 620.85.02 Kernel Build Tree, `nvidia_drm` Boot Binding, wlroots/RediWM Flags & `foot.ini` Fixes)

- **Status**: Complete (ISO rebuilt, `nvme0n1p3` + `modos-img` cleanly unmounted; user's pre-existing `nvme0n1p4` chroot mount at `/mnt/modos` left untouched)
- **Canonical Target**: `/mnt/modos/modos.img` (`e2fsck -n`: `ModOS: clean, 318726/3932160 files, 2331947/15728640 blocks`)
- **Final ISO**: `/mnt/modos/modOS-0.1-x86_64.iso` (on `/dev/nvme0n1p3`)
  - **Size**: `2.6G` (`2,589,666.39 KiB` / `2528.97 Mbytes` zstd level 15 `LiveOS/squashfs.img` inside)
  - **SHA256**: `26f4151ecd32c4f0e1acfc82a24e2ba9f04be42246e5a117b83a23f7defa8eaf`
  - **Volume ID**: `MODOS_LIVE`

### Fixes Applied & Verified
1. **NVIDIA 620.85.02 Built Against `6.12.3-ModOS-Xtreme`**:
   - Staged `/usr/src/linux-headers-6.12.3-ModOS-Xtreme` (`114M`) from `/mnt/modos/lfs-archive/sources/linux-6.12.3` and pointed `/lib/modules/6.12.3-ModOS-Xtreme/{build,source}` to it.
   - Removed stale `nvidia/620.85.02` for `6.18.68_1`, rebuilt and installed `nvidia/620.85.02` for `6.12.3-ModOS-Xtreme`, and ran `depmod -a 6.12.3-ModOS-Xtreme`. Verified via `modinfo -k 6.12.3-ModOS-Xtreme` (`vermagic: 6.12.3-ModOS-Xtreme SMP preempt mod_unload`, `Dual MIT/GPL`).
2. **Modprobe & GRUB Boot Binding**:
   - Created `/etc/modprobe.d/nvidia.conf` (`blacklist nouveau`, `options nouveau modeset=0`, `options nvidia_drm modeset=1 fbdev=1`).
   - Updated `/etc/default/grub` (`GRUB_CMDLINE_LINUX_DEFAULT="quiet loglevel=3 nvidia_drm.modeset=1 nvidia_drm.fbdev=1"`) and `/usr/local/bin/modos-configure-drivers` to keep `nvidia_drm.modeset=1 nvidia_drm.fbdev=1` on NVIDIA hosts (and strip them on non-NVIDIA hosts). Verified via `grub-mkconfig` inside chroot.
3. **wlroots / RediWM & `foot.ini` Fixes**:
   - Updated `/usr/local/bin/start-rediwm` (`sh -n` clean) to export `WLR_NO_HARDWARE_CURSORS=1`, `WLR_DRM_NO_ATOMIC=1`, and `WLR_DRM_NO_MODIFIERS=1` before `exec /usr/bin/dbus-run-session -- /usr/bin/rediwm "$@"`.
   - Replaced `[colors]` with `[colors-dark]` in `/etc/skel/.config/foot/foot.ini`.
   - Verified all updated files and symlinks inside `squashfs.img` via `unsquashfs`.

---

## Phase 8 (Post-Install Boot, Udev Permissions, Compositor & Chrony Fixes): Hybrid Live ISO

- **Status**: Complete (Verified & cleanly unmounted)
- **Canonical Target**: `/mnt/modos/modos.img` (`e2fsck -n`: `ModOS: clean, 302383/3932160 files, 2321212/15728640 blocks`)
- **Final ISO**: `/mnt/modos/modOS-0.1-x86_64.iso`
  - **Size**: `2.6G` (`2,591,385.82 KiB` / `2530.65 Mbytes` zstd level 15 `LiveOS/squashfs.img` inside)
  - **SHA256**: `e04804c89ad3435d7875ed7b46a4d092e78fc3f2ccfe20289bf37e5f25c51953`
  - **Volume ID**: `MODOS_LIVE`

### Fixes Applied & Verified
1. **GRUB `initrd` Generation Fix**: Patched `/etc/grub.d/10_linux` (`full_version="${basename#vmlinuz-}"`, searching `"initramfs-${full_version}.img" "initrd-${full_version}.img"` first), set `/boot/initramfs-ModOS-Xtreme.img` to `0644`, created `/var/lib/os-prober`, and verified inside chroot that `grub-mkconfig` emits `Found initrd image: /boot/initramfs-ModOS-Xtreme.img` and `initrd /boot/initramfs-ModOS-Xtreme.img` directly underneath `linux /boot/vmlinuz-ModOS-Xtreme ...`.
2. **Device Permissions & Boot Udev Trigger**: Created `/etc/udev/rules.d/70-modos-devices.rules` (`card*` `video` `0660`, `renderD*` `render` `0660`, `event*` `input` `0660`), confirmed `video`, `render`, `input`, and `seat` in `/etc/group` and Calamares `users.conf`, and added `/etc/dinit.d/udev-trigger` (`/etc/dinit.d/scripts/udev-trigger.sh`, linked in `/etc/dinit.d/boot.d/`) so coldplugged devices receive rule permissions on boot.
3. **Hardware-Aware `start-rediwm`**: Updated `/usr/local/bin/start-rediwm` (`0755`) to export `XDG_RUNTIME_DIR="/run/user/$(id -u)"` (with `/tmp/runtime-$(id -u)` fallback) and `WLR_RENDERER=gles2`, automatically enabling `WLR_RENDERER_ALLOW_SOFTWARE=1`, `LIBGL_ALWAYS_SOFTWARE=1`, and `WLR_NO_HARDWARE_CURSORS=1` on VMs/software fallbacks while keeping hardware acceleration untouched on bare metal (`0x10de`/`0x1002`/`0x8086` + `/dev/dri/renderD*`).
4. **Fixed `chronyd` Service**: Replaced single-quoted inline `/bin/sh -c` in `/etc/dinit.d/chronyd` with `/etc/dinit.d/scripts/chronyd.sh` (`install -d -m 750 -o chrony -g chrony /run/chrony /var/lib/chrony` + `exec /usr/bin/chronyd -n -u chrony`). Verified `dinit-check -d /etc/dinit.d boot` (`No problems found.`).
5. **ISO & QEMU Verification (`~/modos-build/qemu-udev-smoke.log`)**:
   - Verified `10_linux`, `70-modos-devices.rules`, `start-rediwm`, `chronyd`, and `udev-trigger` inside `squashfs.img` via `unsquashfs`.
   - Booted `/mnt/modos/modOS-0.1-x86_64.iso` in headless QEMU (`-enable-kvm -cpu host`): confirmed `[{+}     ] chronyd (pid: 627)`, `[{+}     ] seatd (pid: 626)`, `[{+}     ] udev-trigger`, `/dev/dri/card0` owned by `root:video` (`crw-rw----`), `/dev/input/event0..3` owned by `root:input` (`crw-rw----`), and clean `poweroff`.
   - Verified `mount | grep modos`: `NONE (0 active modos mounts)`.

---

## Phase 7+++ (`tty1` `rediwm` Auto-Launch on Installed Systems & Headless QEMU Smoke Test)

- **Status**: Complete (Verified & cleanly unmounted)
- **Canonical Target**: `/mnt/modos/modos.img` (`e2fsck -n`: `ModOS: clean, 302376/3932160 files, 2321206/15728640 blocks`)
- **Final ISO**: `/mnt/modos/modOS-0.1-x86_64.iso`
  - **Size**: `2.6G` (`2,591,385.35 KiB` / `2530.65 Mbytes` zstd level 15 `LiveOS/squashfs.img` inside)
  - **SHA256**: `259b9694bf8b18eb1108309995cb56624fabfbbdf4d9c2acaf29a7898ae8aafa`
  - **Volume ID**: `MODOS_LIVE`

### Changes & Verification
1. **Installed-System `tty1` → `rediwm` Auto-Launch**:
   - Created `/etc/skel/.bash_profile` and updated `/etc/skel/.profile` (`root:root 0644`, sourcing `~/.bashrc`) to set `XDG_RUNTIME_DIR="/run/user/$(id -u)"` (with `/tmp/runtime-$(id -u)` fallback) and `exec /usr/local/bin/start-rediwm` (or `exec rediwm`) on `/dev/tty1` for non-root users only when `/run/initramfs/live` and `/run/live/medium` do not exist.
   - Updated `/etc/dinit.d/scripts/bootmisc.sh` (`0755`) to create `/run/user` (`chmod 1777 /run/user`) so non-root users can create their `0700` runtime directory at login, and added `/tmp/runtime-$(id -u)` fallback to `/usr/local/bin/start-rediwm` (`0755`).
   - Verified `sh -n` across all 4 scripts, `dinit-check -d /etc/dinit.d boot` (`No problems found.`), `etc/dinit.d/boot.d/seatd -> ../seatd`, and `unsquashfs -ll` inside `squashfs.img`.
2. **Headless QEMU Smoke Test (`~/modos-build/qemu-live-smoke-hostcpu.log`)**:
   - **With `-enable-kvm -cpu host`**: Booted `/mnt/modos/modOS-0.1-x86_64.iso` to `modos login:` in 16s; logged in on `ttyS0` and verified `dinitctl list`: `seatd`, `dbus`, `polkitd`, `udevd`, `NetworkManager`, `bluetoothd`, `zram`, `agetty-tty2`, `agetty-ttyS0` running (`{+} `), `/run/initramfs/live` (`dr-xr-xr-x`), and `/run/user` (`drwxrwxrwt 1777`).
   - **Observations**: Default QEMU `qemu64` CPU (without `-cpu host`) hit `SIGILL` (`signal 4`) on `/usr/bin/busybox seedrng` (`[-] busybox-1.34.1_12` not installed as Void pkg; host-built MLFS `busybox` requires host CPU extensions), and `chronyd` exited with status `2`.
3. **Mount Status**: `mount | grep modos` -> `NONE (0 active modos mounts)`.

---

## Phase 7++ (Calamares Target `dracut` Fix & Hybrid Live ISO Rebuild)

- **Status**: Complete (Verified & cleanly unmounted)
- **Canonical Target**: `/mnt/modos/modos.img` (`e2fsck -n`: `ModOS: clean, 302375/3932160 files, 2321205/15728640 blocks`)
- **Final ISO**: `/mnt/modos/modOS-0.1-x86_64.iso`
  - **Size**: `2.6G` (`2,591,385.68 KiB` / `2530.65 Mbytes` zstd level 15 `LiveOS/squashfs.img` inside)
  - **SHA256**: `2ff43bb6d0eefaf5de8565fc9618c0e1903c8af2b757fefff454b2115810d76a`
  - **Volume ID**: `MODOS_LIVE`

### Root Cause & Target `dracut` Fix
1. **Reproduced Root Cause**: Running `dracut -f --hostonly --kver 6.12.3-ModOS-Xtreme /tmp/test-target-initramfs.img` inside chroot exited `1` with `dracut[E]: Module 'dmsquash-live' cannot be installed.` because `/etc/dracut.conf.d/10-modos-live.conf` (`add_dracutmodules+=" dmsquash-live pollcdrom "`) was copied to the installed target by `unpackfs`.
2. **Separated Live vs Target Configs**:
   - Kept `/etc/dracut.conf.d/10-modos-live.conf` and the live `80287166`-byte `/boot/initramfs-ModOS-Xtreme.img` untouched for the live ISO.
   - Added `/usr/local/bin/modos-target-dracut-config` (`0755`) and `/etc/calamares/modules/shellprocess-target-dracut.conf`, ordered immediately before `dracut` in `/etc/calamares/settings.conf`, to remove `/etc/dracut.conf.d/10-modos-live.conf` on the installed target and write `/etc/dracut.conf.d/10-modos-target.conf` (`omit_dracutmodules+=" dmsquash-live pollcdrom "` + `ext4`, `nvme`, `ahci`, `virtio_blk`, `virtio_pci`, `virtio_gpu`, `bochs`, `qxl`, `vmwgfx`, `amdgpu`, `radeon`, `i915`).
   - Updated `/etc/calamares/modules/dracut.conf` with `--no-hostonly-cmdline` (`initramfsName: /boot/initramfs-ModOS-Xtreme.img`) and removed stale `/boot/initramfs-6.12.3-ModOS-Xtreme.img`.
3. **Verified**:
   - Target `dracut` verification (`--confdir /tmp/testroot/etc/dracut.conf.d -f --hostonly --no-hostonly-cmdline --kver 6.12.3-ModOS-Xtreme`) returned `TARGET_DRACUT_EXIT=0` (`55M` image, `0` `dmsquash-live`/`pollcdrom` entries).
   - `sh -n /usr/local/bin/modos-target-dracut-config` and 10s offscreen `calamares -d` confirmed `CppJobModule "shellprocess@target-dracut" loading complete.` with zero YAML/module errors.
   - Verified `unsquashfs -ll`, `grub.cfg` NVIDIA blacklist count `2`, `e2fsck -n`, and `mount | grep modos`: `NONE (0 active modos mounts)`.

---

## Phase 7+ (DRM / GPU Discovery Fix & Hybrid Live ISO Rebuild)

- **Status**: Complete (Verified & cleanly unmounted)
- **Canonical Target**: `/mnt/modos/modos.img` (`e2fsck -n`: `ModOS: clean, 302374/3932160 files, 2327003/15728640 blocks`)
- **Final ISO**: `/mnt/modos/modOS-0.1-x86_64.iso`
  - **Size**: `2.7G` (`2,614,600.33 KiB` / `2553.32 Mbytes` zstd level 15 `LiveOS/squashfs.img` inside)
  - **SHA256**: `0c7ee9aef622481a002aea8eb02611d24682aba271da52f0ac4df31b83d068f2`
  - **Volume ID**: `MODOS_LIVE`

### DRM / GPU Auto-Discovery Fixes Applied
1. **Live Initramfs (`10-modos-live.conf`)**: Added `/etc/dracut.conf.d/10-modos-live.conf` (`dmsquash-live pollcdrom` + `squashfs`, `overlay`, `loop`, `isofs`, `iso9660`, `ext4`, `nvme`, `ahci`, `virtio_blk`, `virtio_pci`, `virtio_gpu`, `bochs`, `qxl`, `vmwgfx`, `cirrus`, `vboxvideo`, `amdgpu`, `radeon`, `i915`) and regenerated `initramfs-ModOS-Xtreme.img` (`77M`), syncing it to `/boot/`, `/mnt/modos/`, and `~/modos-build/iso-staging/boot/`.
2. **Boot-Time Modalias Probing**: Added `/etc/modules-load.d/10-modos-drm.conf` and updated `/etc/dinit.d/scripts/modules.sh` to probe VirtIO bus modaliases (`/sys/bus/virtio/devices/*/modalias`), PCI display controllers (`0x03*`, preserving `simpledrm` when `modprobe.blacklist=nvidia` is active on RTX bare metal), and virtual DRM fallbacks. Verified `dinit-check -d /etc/dinit.d boot` (`No problems found.`).
3. **`mod-installer` Hardening**: Updated `/usr/local/bin/mod-installer` (`chmod 0755`, syntax verified with `sh -n`) to probe VirtIO/PCI display modaliases + fallback DRM modules, trigger `udevadm` across `pci`, `virtio`, `drm`, `block`, `input`, wait up to 5s for `/dev/dri/card*`, select hardware `cage` vs `WLR_RENDERER=pixman` (`LIBGL_ALWAYS_SOFTWARE=1`) or `linuxfb` fallback, and keep the `XDG_RUNTIME_DIR` fallback.
4. **Clean Shutdown**: Verified `unsquashfs -ll` on key files, verified `modprobe.blacklist=nvidia,nvidia_drm,nvidia_modeset,nvidia_uvm` on live `grub.cfg`, ran `e2fsck -n`, and confirmed `mount | grep modos`: `NONE (0 active modos mounts)`.

---

## Phase 7 (End-to-End Upgrade: Native `mod`, Full Drivers/Gaming/Services, Dark Aero Branding & Bugfixes): Hybrid Live ISO

- **Status**: Complete (Verified & cleanly unmounted)
- **Workspace**: `/home/legion/modos-build`
- **Host**: Venom Linux (untouched; `/` and `/boot` unmodified)
- **Canonical Target**: `/mnt/modos/modos.img` (`e2fsck -n`: `ModOS: clean, 302370/3932160 files, 2316189/15728640 blocks`)
- **Final ISO**: `/mnt/modos/modOS-0.1-x86_64.iso`
  - **Size**: `2.6G` (`2,571,436.49 KiB` / `2511.17 Mbytes` zstd level 15 `LiveOS/squashfs.img` inside)
  - **SHA256**: `1f4c64646ff398e3e0ca745529c095366648b32e778127678b480aaaa46a8194`
  - **Volume ID**: `MODOS_LIVE` (hybrid UEFI + BIOS GRUB via `grub-mkrescue` + `xorriso`)

### Summary of End-to-End Upgrade
1. **Deep Functional Fork of `mod` (`libmod.so.6` + `mod-*` + `MOD_*`):**
   - Decoupled `~/modos-build/src/xbps` and `~/modos-build/src/mod.c` from XBPS naming: built `libmod.so.6.0.0`, `/usr/lib/pkgconfig/libmod.pc`, `/usr/libexec/mod/mod-*`, `/usr/bin/mod`, and `/usr/bin/mod-*` symlinks; removed obsolete `/usr/lib/libxbps*`, `/usr/libexec/mod/xbps-*`, and `/etc/xbps.d`.
   - Switched paths & env vars to `/var/db/mod`, `/var/cache/mod`, `/etc/mod.d`, `/usr/share/mod.d`, `MOD_CONFIG_DIR`, `MOD_ARCH`, `MOD_TARGET_ARCH`, `MOD_SYSLOG`, `MOD_STAGING`, `MOD_PASSPHRASE`, and fixed `libfetch` OpenSSL default CA verification (`SSL_CTX_set_default_verify_paths` + `SSL_CERT_FILE` fallback).
   - Configured `/etc/mod.d/` including `40-void-multilib-nonfree.conf` alongside `00-modos.conf`, `10-void-main.conf`, `20-void-multilib.conf`, and `30-void-nonfree.conf`.
2. **Pre-Installed Drivers, Gaming Stack & Core `dinit` Services:**
   - Installed 167 packages (zero `elogind`): `linux-firmware*`, `mesa-vulkan-radeon`, `mesa-vulkan-intel`, 32-bit Mesa/Vulkan/`libglvnd-32bit` multilib, `egl-wayland2` (+ 32-bit), `pciutils`, `nvidia` + `nvidia-dkms-620.85.02_1` + `nvidia-libs` (+ 32-bit), `NetworkManager`, `bluez`, `chrony`, `xdg-desktop-portal*`, `swaybg`, `Thunar`, `fastfetch`, `papirus-icon-theme`, `xcursor-themes`, `xcursor-vanilla-dmz-aa`, and `zramen`.
   - Built `nvidia.ko.zst`, `nvidia-drm.ko.zst`, `nvidia-modeset.ko.zst`, and `nvidia-uvm.ko.zst` (`620.85.02`, `Dual MIT/GPL`) against `6.12.3-ModOS-Xtreme` (`depmod -a 6.12.3-ModOS-Xtreme`), then cleaned `/var/cache/mod/*.xbps*` and unmounted the temporary kernel source bind.
   - Configured native `dinit` units and `/etc/dinit.d/boot.d/` (`waits-for.d = boot.d`): `dbus`, `seatd`, `polkitd`, `NetworkManager`, `bluetoothd`, `chronyd`, `zram`, plus PipeWire/WirePlumber session launch in `/usr/local/bin/start-rediwm`. Verified `dinit-check -d /etc/dinit.d boot` (`No problems found.`).
   - Added `modprobe.blacklist=nvidia,nvidia_drm,nvidia_modeset,nvidia_uvm` to live ISO `grub.cfg` and added Calamares `shellprocess@hardware-drivers` (`/usr/local/bin/modos-configure-drivers`) to configure `/etc/modprobe.d/nvidia.conf` + `nvidia-drm.modeset=1` on NVIDIA hardware or blacklist NVIDIA on non-NVIDIA hardware.
3. **Hexagonal Logo, 4K Dark Aero Branding & `/etc/skel` Presets:**
   - Processed attached hexagonal "M" emblem into transparent `#e6e9ef` PNGs (`/etc/calamares/branding/modos/{logo.png,icon.png}`, `/usr/share/pixmaps/modos-logo.png`, `/usr/share/icons/hicolor/256x256/apps/modos.png`) and generated 4K `3840x2160` wallpapers (`/usr/share/backgrounds/modos/{modos-dark-aero.png,modos-installer-bg.png}` + user wallpaper collection).
   - Configured monochrome Dark Aero Calamares `branding.desc`, `stylesheet.qss`, and QML `show.qml`.
   - Configured `/etc/environment` and `/etc/skel` (`gtk-3.0`, `gtk-4.0`, `rediwm/config.toml`, `foot/foot.ini`, `fastfetch/config.jsonc`, `.bashrc`, `.profile`) with `root:root` ownership.
4. **OS/GRUB Identity & Calamares Bugfixes:**
   - Updated `/etc/os-release`, `/usr/lib/os-release`, `/etc/lsb-release`, `/etc/issue`, and `/etc/default/grub` (`GRUB_DISTRIBUTOR="modOS"`, `GRUB_DISABLE_OS_PROBER=false`).
   - Added `shellprocess@remove-live-user` before `users` in `/etc/calamares/settings.conf`, updated `shellprocess@modos-cleanup` (`%wheel ALL=(ALL:ALL) ALL`), verified `mount.conf` (`efivarfs`), and verified `/usr/libexec/dbus-daemon-launch-helper` (`-rwsr-x--- root:dbus`).
   - Verified `mod -D`, `dinit-check`, offscreen `calamares -d` smoke test, `unsquashfs -ll`, rebuilt ISO, ran `e2fsck -n`, and verified `mount | grep modos`: `NONE (0 active modos mounts)`.

---

## Earlier Phase 6 (Initial Hybrid Live ISO)

- **Status**: Complete (Verified & cleanly unmounted)
- **Workspace**: `/home/legion/modos-build`
- **Host**: Venom Linux (untouched; `/` and `/boot` unmodified)
- **Canonical Target**: `/mnt/modos/modos.img` (`e2fsck -n`: `ModOS: clean, 167876/3932160 files, 1786738/15728640 blocks`)
- **Final ISO**: `/mnt/modos/modOS-0.1-x86_64.iso`
  - **Size**: `2.1G` (`2,090,233.89 KiB` zstd level 15 `LiveOS/squashfs.img` inside)
  - **SHA256**: `7c442b638258914b51fe12a79ecbb57044742c40cdd06306cc342a8c418d1602`
  - **Volume ID**: `MODOS_LIVE` (hybrid UEFI + BIOS GRUB 2.12 via `grub-mkrescue` + `xorriso`)

### End-to-End Calamares Audit & Fixes Applied
1. **Missing Runtime Dependencies Installed via `mod -S -y`**:
   - **`tzdata-2026f_1`**: Provided `/usr/share/zoneinfo/{zone.tab,zone1970.tab,iso3166.tab}` (root cause of the `locale` step crash when clicking Next from `welcome`, where `TimeZone.cpp` failed to load `zone.tab` and `LocalePage` dereferenced null `currentLocation()`).
   - **`glibc-locales-2.41_1`**: Provided `/etc/default/libc-locales` and `/usr/share/i18n/{locales,charmaps}`.
   - **`rsync-3.5.2_1`**: Required by `unpackfs` to copy SquashFS rootfs onto target partitions.
   - **`setxkbmap-1.3.5_1`, `kbd-2.9.0_1`, `ckbcomp-1.249_1`**: Required by `keyboard` module.
   - Verified `ldd` across all `.so` modules in `/usr/lib64/calamares/modules/` and QML imports against `/usr/lib/qt6/qml/` (`QtQuick`, `Qt5Compat`, `QtQml`, `QtWayland`) — zero missing libraries or QML modules.
2. **Hardened Every Calamares Module Config (`/etc/calamares/modules/`)**:
   - `locale.conf`: `region: "Asia"`, `zone: "Jerusalem"`, `localeGenPath: "/etc/locale.gen"`, `adjustLiveTimezone: false`, `useGeoIP: false`, `geoip: { style: "none" }`.
   - `/etc/locale.gen` + `/usr/bin/locale-gen` (`chmod 755`): Generated `/etc/locale.gen` (`en_US.UTF-8`, `en_IL` enabled) and added `localedef`-based `/usr/bin/locale-gen` so `localecfg` succeeds cleanly on target.
   - `keyboard.conf`: Configured `/etc/X11/xorg.conf.d/00-keyboard.conf` and `kwin: false`.
   - `mount.conf`: Added `proc`, `sysfs`, `/dev` bind, `tmpfs /run`, `/run/udev` bind, and `efivarfs` (`efi: true`) so `dracut`, `grub-install`, and `efibootmgr` work in target chroot.
   - `umount.conf`, `luksbootkeyfile.conf`, `localecfg.conf`: Added explicit configs.
   - `finished.conf`: Set `restartNowCommand: "/usr/bin/reboot"` (replacing systemd `systemctl -i reboot`).
   - `partition.conf`: Set `luksGeneration: luks1`, `defaultPartitionTableType: "gpt"`, `defaultFileSystemType: "ext4"`, `initialPartitioningChoice: none` (safe for multi-boot `/dev/nvme0n1`).
   - `bootloader.conf`: Set `efiBootloaderId: "modOS"`, `grubInstall: "grub-install"`, `grubMkconfig: "grub-mkconfig"`, `grubCfg: "/boot/grub/grub.cfg"`, `installEFIFallback: true`.
   - `/etc/group`: Added `users`, `storage`, `optical`, `network`, `autologin` (alongside `wheel`, `audio`, `video`, `seat`, `input`, `render`) to match `users.conf`.
   - Verified `unpackfs.conf` (`source: "/run/initramfs/live/LiveOS/squashfs.img"`) matches `dracut` `dmsquash-live-root.sh` and `/boot/{vmlinuz-ModOS-Xtreme,initramfs-ModOS-Xtreme.img}` are inside SquashFS.
3. **Smoke Test & Verification**:
   - Ran `QT_QPA_PLATFORM=offscreen LIBGL_ALWAYS_SOFTWARE=1 LANG=C.UTF-8 LC_ALL=C.UTF-8 /usr/bin/calamares -d` inside chroot with modOS's own `dbus-daemon` + `polkitd` (`~/modos-build/calamares-smoke.log`):
     - `welcome`, `locale` (`326` locales loaded), `keyboard` (`184` models, `45` groups), `partition` (`pmsfdiskbackendplugin` loaded, `/dev/nvme0n1` + `p1`..`p4` detected), `users`, `summary`, `machineid`, `luksbootkeyfile`, `shellprocess@modos-session`, `shellprocess@modos-cleanup`, `umount`, `finished`, and QML `show.qml` all loaded cleanly (`8 view steps loaded`, all 4 mandatory requirements `storage`, `ram`, `root`, `partitions` satisfied).
   - Verified `dinit-check -d /etc/dinit.d boot` (`No problems found.`), `mod -r /mnt/modos-img -D` (`exit 0`), `unsquashfs -ll` on key files, rebuilt `/mnt/modos/modOS-0.1-x86_64.iso`, and unmounted all targets (`mount | grep modos`: `NONE (0 active modos mounts)`).
