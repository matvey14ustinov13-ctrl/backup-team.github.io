# Zynx Linux

An Arch-based **installation medium** with a graphical, offline installer. The
installer is written in **C + GTK3** — no Python, no terminal window, no network
access. The medium boots straight into the installer; the installed system uses
the **Niri** Wayland desktop.

- Interface and installed system: English (default locale `en_US.UTF-8`) or
  Russian (`ru_RU.UTF-8`); other locales are not shipped. Keyboard `us`/`ru`.
- Editions: **Niri Full**, **Niri Minimal**, **Console**.
- **Niri** Wayland compositor with a tiling workflow, rounded windows, focus
  ring, borders, shadows, gaps and animations, Zynx wallpaper (`swaybg`) and
  **fuzzel** as the application launcher. There is no display manager: the
  installer enables `getty@tty1`, and the user's login shell starts
  `niri-session` on first boot.
- The installation medium itself has **no live desktop and no live user**: it
  runs only the graphical installer inside the `cage` kiosk compositor.
- Applications: **Firefox** (browser), **foot** (terminal with a dark JetBrains
  Mono theme), **yazi** (Files — terminal file manager with a custom theme),
  **Celluloid** (the only media player) and **7zip** (archive engine). Everything
  else is deliberately not installed.
- Shell quality of life: `ls` → **eza**, `cat` → **bat**, `cd` → **zoxide** (bash,
  zsh and fish). Screen locking with **swaylock** and **swayidle** (5 min idle,
  before sleep); `Mod+L` or `Mod+Escape` locks the screen immediately.
- Icons: **Papirus** theme plus Lucide-based icons for the Zynx entries.
- Key bindings (installed Niri session): `Mod+T` terminal, `Mod+E` Files
  (yazi), `Mod+F` Firefox, `Mod+D` launcher, `Mod+L` lock, `Mod+Q` close window.
- Login shell for the new user: **bash**, **zsh** or **fish**.
- Separate `/home` partition, configurable root size and an optional
  **swap file** (0/2/4/8 GiB).
- Formatting is **off by default**; the installer shows the exact partition plan
  before writing anything.
- Optional “Make Zynx the default boot entry” switch (UEFI `BootOrder`).
- Magic SysRq (REISUB) enabled on the installation medium and the installed
  system.
- Syslinux/systemd-boot on the medium and GRUB on the installed system,
  `fstrim.timer`, `mkfs.ext4 -m 1`, retry logic for slow partition device nodes
  and an install log copied to the target.

## Boot behaviour

The medium auto-logs `root` in on tty1 and `/root/.bash_profile` starts
`cage -s -- /usr/local/bin/zynx-gui`, so the graphical installer opens
automatically. If the installer exits, a fallback root shell lets you relaunch
it with `zcage` or reboot. There is no desktop session on the medium.

## Download

The ISO is larger than GitHub's 2 GiB per-asset limit, so each release is a
**split 7z archive** (`zynx-YYYY.MM.DD-release.7z.001`, `.002`, …) with the ISO,
its `.sha256`, `README.md` (full bilingual guide), `INSTALL.txt` (short guide)
and `SHA256SUMS.txt`. Download **all** parts into one folder and extract the
first one: `7z x zynx-YYYY.MM.DD-release.7z.001` (package `7zip` on Arch,
`p7zip-full` on Debian/Ubuntu) or with 7-Zip/WinRAR on Windows. Verify the SHA256
and write the image with `dd` or Rufus (DD mode). See `README.md` inside the
archive for the full bilingual guide.

## Requirements

- x86_64, 2 GiB RAM, 12 GiB disk (16 GiB recommended).
- UEFI or BIOS; Secure Boot must be disabled.
- USB drive of 4 GB or more.

## Repository layout

```
installer/zynx-gui.c                  GTK3 installer (C)
profile/                              archiso profile
  airootfs/usr/local/bin/zynx-install  privileged engine (bash)
  airootfs/usr/local/share/zynx/       post-install target configuration
  airootfs/etc/                        installation-medium configuration
  packages.x86_64                      package set
  profiledef.sh                        archiso settings
build-arch-amdgpu-shell.sh            ISO builder (run as root on Arch)
tools/                                syntax checks, tests, release packaging
```

## Building the ISO

On Arch Linux x86_64 as root:

```bash
sudo bash build-arch-amdgpu-shell.sh
```

Optional environment variables:

```bash
BUILD_ROOT=/var/tmp/zynx-build OUT_DIR=/var/tmp/zynx-out \
    sudo -E bash build-arch-amdgpu-shell.sh
```

The builder installs missing host packages (`archiso`, `gcc`, `gtk3`,
`pkgconf`, `squashfs-tools`, …), compiles `installer/zynx-gui.c`, assembles the
profile, generates the wallpaper and runs `mkarchiso`. The ISO and its SHA256
checksum are written to `OUT_DIR` (default `./out`).

To validate the profile and compile the installer without building the ISO:

```bash
VALIDATE_ONLY=1 bash build-arch-amdgpu-shell.sh
```

## Tests

Run on Arch Linux as root:

```bash
bash tools/check-syntax.sh
bash tools/test-disk-list.sh
bash tools/test-partition-detect.sh
bash tools/test-noformat-mount.sh
bash tools/test-format-layout.sh
bash tools/test-gui.sh          # needs Xvfb + ImageMagick
bash tools/test-gui-flow.sh     # needs Xvfb + ImageMagick + xdotool
```

The tests use loop devices and temporary mounts; they do not touch real disks.

## Installer options (engine)

```
zynx-install --auto --disk /dev/sda --user alex --user-password secret \
    --root-password '' --hostname zynx --timezone UTC \
    --locale en_US.UTF-8 --keyboard us --edition full --shell bash \
    --root-size 40 --swap 4 [--format|--no-format] [--no-default-boot] --yes
```

`--format` creates BIOS boot + ESP + root + `/home`; without it the largest
existing Linux root filesystem is reused and `/home` is preserved.

## License

GPL v3. Arch Linux packages and the Linux kernel keep their own licenses.

## Current build

**2026.12.08.1** — the first working release, revision .1: the image was
installed from this very medium on real hardware and boots into the Niri
desktop; this revision fixes the default terminal font (`foot.ini` now uses
`JetBrainsMono Nerd Font Mono` with monospace fallbacks and `dpi-aware=yes`).
ISO `zynx-2026.12.08.1-x86_64.iso`, 2,187,821,056 bytes (2.04 GiB), SHA256
`bf3c1cd3da7415f29c3b089b6d986d8a48de6577e11d996a1d780d684218e2be`.
Published as a split 7z archive: `zynx-2026.12.08.1-release.7z.001`
(1,992,294,400 bytes) and `zynx-2026.12.08.1-release.7z.002`
(182,223,278 bytes).
