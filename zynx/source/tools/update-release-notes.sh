#!/usr/bin/env bash
# Regenerate out/release-notes-v1.0.md from the finished ISO and the split ZIP
# checksums.  Usage: update-release-notes.sh [ISO_PATH] [PARTS_DIR]
set -euo pipefail
PROJ="${PROJ:-/mnt/c/MATEYKA/OPENCODE AI}"
ISO="${1:-$(ls -t /root/zynx-build/out/zynx-*-x86_64.iso \
                    /root/arch-amdgpu/out/zynx-*-x86_64.iso 2>/dev/null | head -1)}"
PARTS_DIR="${2:-/root/zynx-release/out}"
NAME="zynx-1.0-release"

[[ -f "$ISO" ]] || { echo "ISO not found: $ISO" >&2; exit 1; }
ISO_BASE=$(basename "$ISO")
ISO_SHA=$(sha256sum "$ISO" | awk '{print $1}')
ISO_GIB=$(awk -v b="$(stat -c %s "$ISO")" 'BEGIN { printf "%.2f", b/1073741824 }')

SUMS="$PARTS_DIR/SHA256SUMS-parts.txt"
part_sha() {
    local f="$1"
    if [[ -f "$SUMS" ]]; then
        awk -v f="$f" '$2 == f { print $1; found=1 } END { if (!found) print "see SHA256SUMS-parts.txt" }' "$SUMS"
    else
        echo "see SHA256SUMS-parts.txt"
    fi
}
Z01=$(part_sha "$NAME.z01")
Z02=$(part_sha "$NAME.z02")
ZIP=$(part_sha "$NAME.zip")

cat >"$PROJ/out/release-notes-v1.0.md" <<EOF
## Zynx Linux 1.0

An Arch-based **installation medium** with a **graphical installer written in
C + GTK3** — no Python, no terminal, no network needed during installation.
The medium boots straight into the installer inside the Cage kiosk compositor;
there is no live desktop and no live user.  The installer copies the medium's
system to the target disk, sets up GRUB for BIOS and UEFI and configures the
new system in a chroot.  The installed system uses the **Niri** Wayland
desktop.

### What's inside

- **Editions:** Niri Full, Niri Minimal, Console.
- **Niri desktop** on first boot of the installed system (no display manager:
  the tty1 login starts the session).
- **One app per job:** Firefox is the browser, foot the terminal, yazi the file
  manager, Celluloid the only media player, 7zip the archive engine.
- **Login shell** for the new user: bash, zsh or fish.
- **Separate \`/home\` partition**, configurable root size (default 40 GiB) and an
  optional **swap file** (0 / 2 / 4 / 8 GiB).
- **Formatting is OFF by default.** With formatting off the largest existing Linux
  root filesystem is reused and \`/home\` is preserved; the installer always shows
  the exact partition plan before writing anything.
- **Make Zynx the default boot entry** switch (UEFI \`BootOrder\` via \`efibootmgr\`);
  when it is off the firmware boot order is not touched.
- **Magic SysRq (REISUB)** enabled on the medium and in the installed system.
- English interface and English installed system (\`en_US.UTF-8\`, keyboard \`us\`).
- Priority fixes: \`mkfs.ext4 -m 1\`, \`fstrim\` of the target filesystems, install log
  copied to \`/var/log/zynx-install.log\`, retry loop while waiting for partition
  device nodes.
- Minimum disk size 12 GiB (16 GiB recommended).

### Installation medium

- The graphical installer starts **automatically on tty1**. If it exits, run
  \`zcage\` from the fallback root shell to start it again.
- There is **no live desktop, no live user and no passwordless tty3 shell**.
- Boot loaders: **syslinux (BIOS)** and **systemd-boot (UEFI)** on the medium; the
  installed system uses **GRUB** for both BIOS and UEFI.

### Download

The image is **$ISO_GIB GiB**, which is above GitHub's 2 GiB per-asset limit, so the
archive is published as a **split ZIP in three volumes**:

\`\`\`
$NAME.z01   1000 MiB   first volume
$NAME.z02   1000 MiB   second volume
$NAME.zip            last volume
\`\`\`

Download **all three** files into the same folder, then:

- **Windows:** open $NAME.zip with 7-Zip or WinRAR (they read \`.z01\`/\`.z02\`
  automatically) and extract.
- **Linux / macOS:**
  \`\`\`bash
  zip -s 0 $NAME.zip --out zynx-1.0-full.zip
  unzip zynx-1.0-full.zip
  \`\`\`

The archive contains the ISO, its \`.sha256\` checksum, \`README.md\` (full bilingual
guide) and \`INSTALL.txt\` (quick guide).

### Checksums

\`\`\`
ISO  $ISO_SHA  $ISO_BASE
part $Z01  $NAME.z01
part $Z02  $NAME.z02
part $ZIP  $NAME.zip
\`\`\`

Checksums of all archive parts are also in \`SHA256SUMS-parts.txt\` next to the
archives.

### Requirements

- x86_64, 2 GiB RAM, 12 GiB disk (16 GiB recommended).
- UEFI or BIOS; **Secure Boot must be disabled** (the medium is not signed).
- USB drive of 4 GB or more, or a virtual machine.

### Quick start

1. Verify and write the ISO (\`dd\` on Linux/macOS, Rufus in DD mode on Windows).
2. Boot the medium; the graphical installer opens automatically on tty1.
3. Choose edition, shell, disk, user account and settings; review the summary.
4. Type the confirmation word, install, remove the medium and reboot.
5. Log in on tty1; Niri starts automatically.

Source code: [\`zynx/source\`](https://github.com/matvey14ustinov13-ctrl/backup-team.github.io/tree/main/zynx/source) ·
Project page: https://matvey14ustinov13-ctrl.github.io/backup-team.github.io/zynx/

License: GPL v3 (Arch Linux packages and the Linux kernel keep their own licenses).

---

### Русский

**Zynx Linux 1.0** — установочный образ на базе Arch Linux с графическим
установщиком на C + GTK3 (без Python и терминала). Образ загружается сразу в
установщик внутри kiosk-композитора Cage; живого рабочего стола и live-пользователя
нет. Установленная система использует рабочий стол **Niri** (Wayland); сессия
запускается при входе на tty1, без дисплейного менеджера.

Внутри: Firefox, терминал foot, файловый менеджер yazi, проигрыватель Celluloid,
7zip; отдельный раздел \`/home\`, настраиваемый размер корня (по умолчанию 40 ГиБ),
необязательный swap-файл, выбор оболочки (bash/zsh/fish), раздельная загрузка
BIOS/UEFI через GRUB.

Образ весит **$ISO_GIB ГиБ**, поэтому скачивание разбито на три тома ZIP:
\`$NAME.z01\`, \`$NAME.z02\` и \`$NAME.zip\`. Скачайте **все три** файла в одну папку
и распакуйте \`.zip\` через 7-Zip/WinRAR (или \`zip -s 0 ... --out ...\` в Linux/macOS).
Внутри — ISO, контрольная сумма \`.sha256\`, \`README.md\` и \`INSTALL.txt\`.

Установщик запускается **автоматически на tty1**. Живого пользователя и
беспарольной root-консоли на tty3 нет; если установщик завершился, выполните
\`zcage\` в запасной консоли. Загрузчики носителя: syslinux (BIOS) и systemd-boot
(UEFI); установленная система загружается через GRUB.

Минимум: 64-битный ПК, 2 ГиБ ОЗУ, 12 ГиБ на диске; флешка от 4 ГБ; Secure Boot
должен быть отключён. Контрольные суммы всех томов — в \`SHA256SUMS-parts.txt\`.
EOF

echo "Written: $PROJ/out/release-notes-v1.0.md"
grep -E '^(ISO|part)' "$PROJ/out/release-notes-v1.0.md"
