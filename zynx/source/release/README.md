# Zynx Linux — installation guide / руководство по установке

This archive contains:

```
zynx-YYYY.MM.DD-x86_64.iso   the installation image
zynx-YYYY.MM.DD-x86_64.iso.sha256
INSTALL.txt                  short plain-text guide (English + Russian)
README.md                    this file
```

> **One archive, one download.** The release is a single **7z** file
> (`zynx-YYYY.MM.DD-release.7z`), about 2 GiB. A normal ZIP would exceed
> GitHub's 2 GiB limit for one release asset, so 7z is used instead.
>
> - **Windows:** open the archive with [7-Zip](https://www.7-zip.org/) (or
>   WinRAR). Recent Windows 11 versions can also open 7z in File Explorer.
> - **Linux:** `7z x zynx-YYYY.MM.DD-release.7z.001` (package `7zip` on Arch,
>   `p7zip-full` on Debian/Ubuntu) or
>   `bsdtar -xf zynx-YYYY.MM.DD-release.7z.001`.
> - **macOS:** 7-Zip or [Keka](https://www.keka.io/).
>
> The ISO is larger than GitHub's 2 GiB per-asset limit, so the release is a
> **split 7z archive** (`zynx-YYYY.MM.DD-release.7z.001`, `.002`, …). Download
> **every part** into one folder first, then extract the `.001` file. 7-Zip,
> WinRAR and `7z x` pick up the remaining volumes automatically.
>
> Extract the ISO, `README.md`, `INSTALL.txt`, `SHA256SUMS.txt` and the `.sha256`
> file into one folder. Some older releases may still be split ZIP volumes:
> download every part into one folder and extract the `.zip` with
> 7-Zip/WinRAR, or on Linux/macOS:
>
> ```bash
> zip -s 0 zynx-1.0-release.zip --out zynx-1.0-full.zip
> unzip zynx-1.0-full.zip
> ```

---

## English

### 1. Check the download

```bash
sha256sum -c zynx-YYYY.MM.DD-x86_64.iso.sha256
```

On Windows (PowerShell):

```powershell
Get-FileHash .\zynx-YYYY.MM.DD-x86_64.iso -Algorithm SHA256
```

Compare the result with the `.sha256` file.

### 2. Write the ISO to a USB drive

The image is a hybrid ISO and boots on both UEFI and BIOS computers. Use a USB
drive of at least 4 GB (all data on it will be erased).

Linux / macOS:

```bash
sudo dd if=zynx-YYYY.MM.DD-x86_64.iso of=/dev/sdX bs=8M status=progress oflag=sync
```

Replace `/dev/sdX` with the whole USB device (for example `/dev/sdb`), **not** a
partition such as `/dev/sdb1`.

Windows: use [Rufus](https://rufus.ie/) in **DD mode**, or
[balenaEtcher](https://www.balena.io/etcher/).

### 3. Boot the installation medium

Open the firmware boot menu (usually F12, F11 or Esc), select the USB drive and
choose **Zynx Linux**. The graphical installer starts automatically on tty1
inside the Cage kiosk compositor. There is no live desktop and no live user.

### 4. Run the installer

The GTK3 installer opens by itself. If it exits, run `zcage` from the fallback
root shell to start it again. The installer is a single program written in C —
no terminal and no Python are involved.

Steps:

1. **Edition** — Niri Full, Niri Minimal or Console; choose the login shell
   (bash, zsh or fish). Full includes Firefox, foot, yazi and Celluloid;
   Minimal drops the media player. The installed Niri session uses `Mod`
   (Super) shortcuts: `Mod+T` terminal, `Mod+E` Files (yazi), `Mod+F` Firefox,
   `Mod+D` launcher. `Mod+L` or `Mod+Escape` locks the screen; `swayidle`
   locks it after 5 minutes idle and before sleep. foot, fuzzel and yazi use
   dark Catppuccin-style themes, Papirus icons and the JetBrains Mono Nerd Font.
2. **Disk** — select the drive. The switch **Format the disk** is **off by
   default**:
   * off — the existing partition table is kept, the largest Linux root
     filesystem is reused, and `/home` is preserved;
   * on — the disk is repartitioned into BIOS boot (1 MiB), ESP (512 MiB),
     root (the size you choose) and `/home` (the rest).
3. **User** — user name, password, optional root password and computer name.
   Leaving the root password blank locks root; use `sudo` instead.
4. **Settings** — time zone, system language (English or Russian; English is
   the default), keyboard, root partition size, swap file size (none, 2, 4 or
   8 GiB) and whether Zynx becomes the default boot entry.
5. **Review** — check the summary and the partition plan, type the confirmation
   word and start the installation.

The machine must have at least 12 GiB of disk space. During installation the
installer copies the medium's system, installs GRUB for BIOS and UEFI, creates
the user, writes `/etc/fstab`, enables a swap file and turns on Magic SysRq.

### 5. After installation

Remove the USB drive and reboot. Log in on tty1 with the account you created;
Niri starts automatically. Administrative commands need `sudo` (the root account
is locked unless you set a root password). Update the system with:

```bash
sudo pacman -Syu
```

### Emergency reboot (SysRq)

If the machine freezes, hold **Alt** and press **SysRq**, then type
**R E I S U B** one key at a time. This writes cached data to disk and reboots
safely. SysRq is enabled on the medium and in the installed system.

---

## Русский

### 1. Проверка загрузки

```bash
sha256sum -c zynx-YYYY.MM.DD-x86_64.iso.sha256
```

В Windows (PowerShell):

```powershell
Get-FileHash .\zynx-YYYY.MM.DD-x86_64.iso -Algorithm SHA256
```

Сравните результат с файлом `.sha256`.

### 2. Запись ISO на USB

Образ гибридный: загружается и на UEFI, и на BIOS. Потребуется флешка от 4 ГБ
(все данные на ней будут стёрты).

Linux / macOS:

```bash
sudo dd if=zynx-YYYY.MM.DD-x86_64.iso of=/dev/sdX bs=8M status=progress oflag=sync
```

`/dev/sdX` — это весь USB-накопитель (например `/dev/sdb`), а **не** раздел
`/dev/sdb1`.

Windows: [Rufus](https://rufus.ie/) в режиме **DD** или
[balenaEtcher](https://www.balena.io/etcher/).

### 3. Загрузка

Откройте меню загрузки прошивки (обычно F12, F11 или Esc), выберите USB и
пункт **Zynx Linux**. Графический установщик запускается автоматически на tty1
внутри kiosk-композитора Cage. Живого рабочего стола и live-пользователя нет.

### 4. Установка

Установщик GTK3 открывается сам. Если он завершился, выполните `zcage` в
запасной root-консоли, чтобы запустить его снова. Установщик — одна программа
на C + GTK3, без терминала и без Python.

1. **Edition** — Niri Full, Niri Minimal или Console; выберите командную
   оболочку (bash, zsh или fish). В Full входят Firefox, foot, yazi и Celluloid;
   в Minimal нет медиаплеера. Горячие клавиши установленной сессии Niri
   (`Mod` = Super): `Mod+T` терминал, `Mod+E` Files (yazi), `Mod+F` Firefox,
   `Mod+D` лаунчер. `Mod+L` или `Mod+Escape` блокирует экран; `swayidle`
   блокирует его через 5 минут простоя и перед сном. Для foot, fuzzel и yazi
   настроены тёмные темы Catppuccin, иконки Papirus и шрифт JetBrains Mono Nerd Font.
2. **Disk** — выберите диск. Переключатель **Format the disk** по умолчанию
   **выключен**:
   * выключен — таблица разделов сохраняется, используется самый большой
     существующий Linux-раздел, `/home` не трогается;
   * включён — диск размечается заново: BIOS boot (1 МиБ), ESP (512 МиБ),
     root (выбранного размера) и `/home` (остаток).
3. **User** — имя пользователя, пароль, необязательный пароль root и имя
   компьютера. Пустой пароль root блокирует root, используйте `sudo`.
4. **Settings** — часовой пояс, язык системы (английский или русский, по
   умолчанию английский), клавиатура, размер root, размер swap-файла (нет, 2, 4
   или 8 ГиБ) и пункт «Сделать Zynx системой по умолчанию».
5. **Review** — проверьте сводку и план разметки, введите слово подтверждения
   и запустите установку.

Минимум 12 ГиБ свободного места. Установщик копирует систему с носителя, ставит
GRUB для BIOS и UEFI, создаёт пользователя, записывает `/etc/fstab`, включает
swap-файл и Magic SysRq.

### 5. После установки

Извлеките USB и перезагрузитесь. Войдите на tty1 под созданным пользователем;
Niri запустится автоматически. Административные команды — через `sudo`.
Обновление системы:

```bash
sudo pacman -Syu
```

### Аварийная перезагрузка (SysRq)

Если система зависла, зажмите **Alt** и нажмите **SysRq**, затем по одной
клавише **R E I S U B**. Система сбросит данные на диск и безопасно
перезагрузится. SysRq включён и на установочном носителе, и в системе.

---

## Notes / Примечания

* Interface languages of the installer and the installed system: English and
  Russian (default locale `en_US.UTF-8`, `ru_RU.UTF-8` also available). Chinese,
  Japanese, Korean and Brazilian Portuguese locales are not shipped.
* The ISO installs offline: no network is needed during installation.
* Secure Boot must be disabled; the medium is not signed.
* The project source is published at
  <https://github.com/matvey14ustinov13-ctrl/backup-team.github.io>.
