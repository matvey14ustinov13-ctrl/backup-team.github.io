#!/usr/bin/env bash
# ============================================================================
# Zynx Linux airootfs customization
#
# archiso runs this script inside the new airootfs chroot after all packages
# are installed and before the squashfs/initramfs are created.
#
# Zynx is an INSTALL-ONLY medium: it boots straight into the graphical
# installer (zynx-gui) inside the Cage kiosk compositor on tty1.  There is no
# live desktop session, no live user and no live root console.
# ============================================================================
set -Eeuo pipefail

log() { printf '[zynx-customize] %s\n' "$*"; }

# ---------------------------------------------------------------------------
# Root shell
# ---------------------------------------------------------------------------
usermod -s /usr/bin/bash root

# ---------------------------------------------------------------------------
# The user created by the installer becomes a member of "wheel"; grant it sudo.
# ---------------------------------------------------------------------------
install -d -m 0750 /etc/sudoers.d
printf '%%wheel ALL=(ALL:ALL) ALL\n' > /etc/sudoers.d/10-wheel
chmod 0440 /etc/sudoers.d/10-wheel
chown root:root /etc/sudoers.d/10-wheel
grep -q '^@includedir /etc/sudoers.d' /etc/sudoers || \
    printf '\n@includedir /etc/sudoers.d\n' >> /etc/sudoers

# ---------------------------------------------------------------------------
# Locales: only Russian and English.  English is the default.
# ---------------------------------------------------------------------------
for loc in en_US ru_RU; do
    sed -i "s/^#${loc}.UTF-8 UTF-8/${loc}.UTF-8 UTF-8/" /etc/locale.gen || true
done
locale-gen
printf 'LANG=en_US.UTF-8\n' > /etc/locale.conf

# ---------------------------------------------------------------------------
# Time, keyboard and hostname
# ---------------------------------------------------------------------------
ln -sf /usr/share/zoneinfo/UTC /etc/localtime
printf 'KEYMAP=us\n' > /etc/vconsole.conf
printf 'zynx\n' > /etc/hostname
cat > /etc/hosts <<'EOF'
127.0.0.1 localhost
::1 localhost
127.0.1.1 zynx.localdomain zynx
EOF

# ---------------------------------------------------------------------------
# Magic SysRq: allow Alt+SysRq R E I S U B when frozen.  The same file is
# installed into the target system.
# ---------------------------------------------------------------------------
sysctl --system >/dev/null 2>&1 || true

# ---------------------------------------------------------------------------
# Files that are owned by packages and were overwritten during pacstrap.
# The overlay copies were created before the packages were installed, so
# restore the Zynx versions here, after the package files are in place.
# ---------------------------------------------------------------------------
if [[ -f /etc/issue.zynx ]]; then
    cp -f /etc/issue.zynx /etc/issue
fi
if [[ -f /etc/os-release ]]; then
    install -Dm644 /etc/os-release /usr/lib/os-release
fi

# ---------------------------------------------------------------------------
# Installer kiosk on tty1.
#
# getty autologs root in on tty1 and /root/.bash_profile starts Cage with the
# GTK installer.  This is the only thing that runs on the installation medium;
# there is no desktop, no browser and no live user.  The /etc/zynx-installer
# marker is removed by the installer, so the profile is inert on the target.
# ---------------------------------------------------------------------------
log "Configuring the installer kiosk"
: > /etc/zynx-installer
chmod 0644 /etc/zynx-installer

install -d -m 0755 /etc/systemd/system/getty@tty1.service.d
cat > /etc/systemd/system/getty@tty1.service.d/autologin.conf <<'EOF'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin root --noclear %I $TERM
EOF
chmod 0644 /etc/systemd/system/getty@tty1.service.d/autologin.conf

cat > /usr/local/bin/zcage <<'EOF'
#!/bin/sh
# Relaunch the Zynx installer from the fallback root shell on the medium.
exec cage -s -- /usr/local/bin/zynx-gui
EOF
chmod 0755 /usr/local/bin/zcage

cat > /root/.bash_profile <<'EOF'
# Zynx installation medium: start the graphical installer in the Cage kiosk
# compositor on tty1.  Cage needs a Wayland seat, which the login session
# provides.  After the installer exits, fall back to a root shell so a failed
# start can be diagnosed; the guard stops the profile from restarting it.
if [ -e /etc/zynx-installer ] && [ -z "${ZYNX_INSTALLER_STARTED:-}" ] \
        && [ -z "${WAYLAND_DISPLAY:-}" ] \
        && [ "$(tty)" = "/dev/tty1" ] \
        && command -v cage >/dev/null 2>&1; then
    export ZYNX_INSTALLER_STARTED=1
    export XKB_DEFAULT_LAYOUT=us
    cage -s -- /usr/local/bin/zynx-gui
    printf '\nThe Zynx installer exited. Run "zcage" to start it again, or "reboot".\n\n'
fi
EOF
chmod 0644 /root/.bash_profile

# ---------------------------------------------------------------------------
# Default desktop session for users created by the installer.
#
# Niri has no display manager: getty on tty1 logs the user in and the login
# shell starts niri-session.  These files are copied into every new home by
# /etc/skel, so the installed system has a working session on first boot.
# ---------------------------------------------------------------------------
install -d -m 0755 \
    /etc/skel/.config/niri \
    /etc/skel/.config/yazi \
    /etc/skel/.config/fuzzel \
    /etc/skel/.config/foot \
    /etc/skel/.config/swaylock \
    /etc/skel/.config/gtk-3.0 \
    /etc/skel/.config/gtk-4.0

cat > /etc/skel/.config/niri/config.kdl <<'EOF'
// Zynx Linux default Niri configuration.
// Dark palette (Catppuccin Mocha inspired): rounded windows, focus ring, thin
// borders, soft shadows, gaps and smooth animations.
input {
    keyboard {
        xkb {
            layout "us,ru"
            options "grp:alt_shift_toggle"
        }
    }
    touchpad {
        tap
        natural-scroll
    }
}

layout {
    gaps 12
    center-focused-column "never"
    default-column-width { proportion 0.5; }

    focus-ring {
        width 2
        active-color "#89b4fa"
        inactive-color "#45475a"
        urgent-color "#f38ba8"
    }
    border {
        width 2
        active-color "#585b70"
        inactive-color "#313244"
        urgent-color "#f38ba8"
    }
    shadow {
        on
        softness 30
        spread 5
        offset x=0 y=6
        color "#00000070"
    }
}

prefer-no-csd

animations {
    window-open {
        duration-ms 180
        curve "ease-out-expo"
    }
    window-close {
        duration-ms 160
        curve "ease-out-quad"
    }
    workspace-switch {
        duration-ms 260
        curve "ease-out-expo"
    }
}

spawn-at-startup "swaybg" "-i" "/usr/share/backgrounds/zynx/zynx-wallpaper.png"
// Lock the screen after 5 minutes idle and right before sleep; power the
// monitors off after 10 minutes.
spawn-at-startup "swayidle" "-w" \
    "timeout" "300" "swaylock -f" \
    "before-sleep" "swaylock -f" \
    "timeout" "600" "niri msg action power-off-monitors"

binds {
    Mod+T { spawn "foot"; }
    Mod+Return { spawn "foot"; }
    Mod+E { spawn "foot" "-e" "yazi"; }
    Mod+F { spawn "firefox"; }
    Mod+D { spawn "fuzzel"; }
    Mod+L { spawn "swaylock" "-f"; }
    Mod+Escape { spawn "swaylock" "-f"; }
    Mod+Q { close-window; }
    Mod+Shift+E { quit; }
    Mod+Left { focus-column-left; }
    Mod+Right { focus-column-right; }
    Mod+Up { focus-window-up; }
    Mod+Down { focus-window-down; }
    Mod+Shift+Left { move-column-left; }
    Mod+Shift+Right { move-column-right; }
    Mod+1 { focus-workspace 1; }
    Mod+2 { focus-workspace 2; }
    Mod+3 { focus-workspace 3; }
    Mod+4 { focus-workspace 4; }
}
EOF

cat > /etc/skel/.config/foot/foot.ini <<'EOF'
# Zynx Linux default foot terminal: dark, translucent, rounded-friendly.
#
# Fonts: foot sizes every cell from the *first* font in the list, so the
# primary entry must be a real monospace face.  "JetBrainsMono Nerd Font Mono"
# is the single-width variant of the patched family (the plain "Nerd Font"
# variant is the same for ASCII, but "Propo" is proportional and would make
# text overlap); "JetBrains Mono" and "monospace" are explicit fallbacks in
# case the Nerd Font package is ever removed.  Without the fallbacks foot
# falls back to a proportional sans-serif and the whole terminal looks
# squashed, which is what earlier builds did.
#
# dpi-aware:  "no" pinned the font to 96 DPI, so on a HiDPI panel or with a
# Niri output scale the glyphs came out tiny and cramped.  "yes" lets foot
# honour the real DPI and keeps the text the same physical size on every
# monitor (identical behaviour on a plain 96 DPI display).
[main]
term=foot
font=JetBrainsMono Nerd Font Mono:size=11, JetBrains Mono:size=11, monospace:size=11
line-height=1.2
pad=16x16
dpi-aware=yes

[scrollback]
lines=10000

[cursor]
style=beam
blink=yes

[colors-dark]
alpha=0.95
background=1e1e2e
foreground=cdd6f4
selection-foreground=1e1e2e
selection-background=89b4fa
cursor=1e1e2e f5e0dc
regular0=45475a
regular1=f38ba8
regular2=a6e3a1
regular3=f9e2af
regular4=89b4fa
regular5=f5c2e7
regular6=94e2d5
regular7=bac2de
bright0=585b70
bright1=f38ba8
bright2=a6e3a1
bright3=f9e2af
bright4=89b4fa
bright5=f5c2e7
bright6=94e2d5
bright7=a6adc8

[colors-light]
alpha=0.95
background=eff1f5
foreground=4c4f69
selection-foreground=eff1f5
selection-background=1e66f5
cursor=eff1f5 1e66f5
regular0=5c5f77
regular1=d20f39
regular2=40a02b
regular3=df8e1d
regular4=1e66f5
regular5=ea76cb
regular6=179299
regular7=acb0be
bright0=6c6f85
bright1=d20f39
bright2=40a02b
bright3=df8e1d
bright4=1e66f5
bright5=ea76cb
bright6=179299
bright7=bcc0cc
EOF

cat > /etc/skel/.config/fuzzel/fuzzel.ini <<'EOF'
# Zynx Linux default fuzzel launcher: dark, rounded, Papirus icons.
[main]
font=JetBrainsMono Nerd Font:size=12
terminal=foot
prompt="  "
icons-enabled=yes
icon-theme=Papirus-Dark
lines=12
width=40
horizontal-pad=20
vertical-pad=14
inner-pad=8
anchor=center

[border]
width=2
radius=12

[colors]
background=1e1e2eee
text=cdd6f4ff
prompt=89b4faff
placeholder=6c7086ff
input=cdd6f4ff
match=89b4faff
selection=313244ff
selection-text=cdd6f4ff
selection-match=89b4faff
border=89b4faff

[dmenu]
exit-immediately-if-empty=yes
EOF

cat > /etc/skel/.config/swaylock/config <<'EOF'
# Zynx Linux default swaylock theme (Catppuccin Mocha inspired).
color=1e1e2e
inside-color=1e1e2e99
inside-clear-color=1e1e2e99
inside-caps-lock-color=1e1e2e99
inside-ver-color=1e1e2e99
inside-wrong-color=1e1e2e99
ring-color=89b4fa
ring-clear-color=f9e2af
ring-caps-lock-color=f9e2af
ring-ver-color=89b4fa
ring-wrong-color=f38ba8
key-hl-color=a6e3a1
bs-hl-color=f38ba8
caps-lock-key-hl-color=a6e3a1
caps-lock-bs-hl-color=f38ba8
line-color=1e1e2e00
line-clear-color=1e1e2e00
line-caps-lock-color=1e1e2e00
line-ver-color=1e1e2e00
line-wrong-color=1e1e2e00
separator-color=00000000
text-color=cdd6f4
text-clear-color=cdd6f4
text-caps-lock-color=cdd6f4
text-ver-color=cdd6f4
text-wrong-color=cdd6f4
font=JetBrainsMono Nerd Font
font-size=24
indicator-radius=120
indicator-thickness=8
EOF

cat > /etc/skel/.config/yazi/yazi.toml <<'EOF'
[mgr]
show_hidden = false
linemode = "size"
EOF

cat > /etc/skel/.config/yazi/theme.toml <<'EOF'
# Zynx Linux default Yazi theme (Catppuccin Mocha inspired).

[mgr]
cwd = { fg = "#89b4fa", bold = true }
find_keyword = { fg = "#f9e2af", bold = true, italic = true, underline = true }
find_position = { fg = "#f5c2e7", bg = "reset", bold = true, italic = true }
symlink_target = { fg = "#94e2d5", italic = true }
marker_copied = { fg = "#1e1e2e", bg = "#a6e3a1" }
marker_cut = { fg = "#1e1e2e", bg = "#f38ba8" }
marker_marked = { fg = "#1e1e2e", bg = "#94e2d5" }
marker_selected = { fg = "#1e1e2e", bg = "#f9e2af" }
count_copied = { fg = "#1e1e2e", bg = "#a6e3a1" }
count_cut = { fg = "#1e1e2e", bg = "#f38ba8" }
count_selected = { fg = "#1e1e2e", bg = "#f9e2af" }
border_symbol = "│"
border_style = { fg = "#585b70" }

[mode]
normal_main = { fg = "#1e1e2e", bg = "#89b4fa", bold = true }
normal_alt = { fg = "#89b4fa", bg = "#313244" }
select_main = { fg = "#1e1e2e", bg = "#f38ba8", bold = true }
select_alt = { fg = "#f38ba8", bg = "#313244" }
unset_main = { fg = "#1e1e2e", bg = "#f9e2af", bold = true }
unset_alt = { fg = "#f9e2af", bg = "#313244" }

[status]
perm_sep = { fg = "#585b70" }
perm_type = { fg = "#a6e3a1" }
perm_read = { fg = "#f9e2af" }
perm_write = { fg = "#f38ba8" }
perm_exec = { fg = "#94e2d5" }
progress_label = { fg = "#cdd6f4", bold = true }
progress_normal = { fg = "#a6e3a1", bg = "#313244" }
progress_error = { fg = "#1e1e2e", bg = "#f38ba8" }

[which]
border = { fg = "#89b4fa" }
border_set = { as = "rounded" }
cols = 3
mask = { fg = "#f9e2af" }
cand = { fg = "#94e2d5" }
rest = { fg = "#6c7086" }
desc = { fg = "#f5c2e7" }
separator_style = { fg = "#585b70" }

[filetype]
rules = [
    { mime = "image/*", fg = "#f9e2af" },
    { mime = "video/*", fg = "#f5c2e7" },
    { mime = "audio/*", fg = "#94e2d5" },
    { mime = "application/{zip,rar,7z*,tar,gzip,xz,zstd,bzip2}", fg = "#f38ba8" },
    { mime = "application/pdf", fg = "#f38ba8" },
    { mime = "application/{msword,rtf,vnd.*}", fg = "#89b4fa" },
    { mime = "*/", fg = "#89b4fa" },
    { name = "*", fg = "#cdd6f4" },
]
EOF

cat > /etc/skel/.config/gtk-3.0/settings.ini <<'EOF'
[Settings]
gtk-theme-name=Adwaita-dark
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Noto Sans 10
gtk-cursor-theme-name=Adwaita
gtk-application-prefer-dark-theme=1
EOF

cat > /etc/skel/.config/gtk-4.0/settings.ini <<'EOF'
[Settings]
gtk-theme-name=Adwaita-dark
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Noto Sans 10
gtk-cursor-theme-name=Adwaita
gtk-application-prefer-dark-theme=1
EOF

cat > /etc/skel/.bash_profile <<'EOF'
# Start Niri on tty1: the installed system has no display manager.
# niri-session re-execs a login shell, which reads this file again; the guard
# (and the explicit -l mode) stop that from looping forever.
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ -z "${ZYNX_NIRI_STARTED:-}" ] \
        && [ "$(tty)" = "/dev/tty1" ] \
        && command -v niri-session >/dev/null 2>&1; then
    export ZYNX_NIRI_STARTED=1
    niri-session -l
    exec bash -l
fi

# Interactive login shells get the modern tool aliases.
[ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"
EOF
cat > /etc/skel/.zprofile <<'EOF'
# Start Niri on tty1: the installed system has no display manager.
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ -z "${ZYNX_NIRI_STARTED:-}" ] \
        && [ "$(tty)" = "/dev/tty1" ] \
        && command -v niri-session >/dev/null 2>&1; then
    export ZYNX_NIRI_STARTED=1
    niri-session -l
    exec zsh -l
fi

# Interactive login shells get the modern tool aliases.
[ -f "$HOME/.zshrc" ] && . "$HOME/.zshrc"
EOF
install -d -m 0755 /etc/skel/.config/fish
cat > /etc/skel/.bashrc <<'EOF'
# Zynx Linux interactive shell: eza instead of ls, bat instead of cat,
# zoxide instead of cd.
if command -v eza >/dev/null 2>&1; then
    alias ls='eza --icons --group-directories-first'
    alias ll='eza -lh --icons --group-directories-first'
    alias la='eza -lah --icons --group-directories-first'
    alias lt='eza --tree --level=2 --icons'
fi
if command -v bat >/dev/null 2>&1; then
    alias cat='bat --paging=never'
fi
if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init bash --cmd cd)"
fi
EOF
cat > /etc/skel/.zshrc <<'EOF'
# Zynx Linux interactive shell: eza instead of ls, bat instead of cat,
# zoxide instead of cd.
if (( $+commands[eza] )); then
    alias ls='eza --icons --group-directories-first'
    alias ll='eza -lh --icons --group-directories-first'
    alias la='eza -lah --icons --group-directories-first'
    alias lt='eza --tree --level=2 --icons'
fi
if (( $+commands[bat] )); then
    alias cat='bat --paging=never'
fi
if (( $+commands[zoxide] )); then
    eval "$(zoxide init zsh --cmd cd)"
fi
EOF
cat > /etc/skel/.config/fish/config.fish <<'EOF'
# Start Niri on tty1: the installed system has no display manager.
if test -z "$WAYLAND_DISPLAY"; and test -z "$ZYNX_NIRI_STARTED"; and test (tty) = /dev/tty1; and command -q niri-session
    set -gx ZYNX_NIRI_STARTED 1
    niri-session -l
    exec fish -l
end

# Modern command-line replacements: ls -> eza, cat -> bat, cd -> zoxide.
if command -q eza
    alias ls='eza --icons --group-directories-first'
    alias ll='eza -lh --icons --group-directories-first'
    alias la='eza -lah --icons --group-directories-first'
    alias lt='eza --tree --level=2 --icons'
end
if command -q bat
    alias cat='bat --paging=never'
end
if command -q zoxide
    zoxide init fish --cmd cd | source
end
EOF
chmod 0644 /etc/skel/.bash_profile /etc/skel/.zprofile \
    /etc/skel/.bashrc /etc/skel/.zshrc \
    /etc/skel/.config/fish/config.fish
chown -R root:root /etc/skel

# ---------------------------------------------------------------------------
# Desktop integration for the installed system.
# ---------------------------------------------------------------------------
install -d -m 0755 /usr/share/applications
cat > /usr/share/applications/yazi.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Files
Comment=Browse files with yazi
Exec=foot -e yazi
Icon=zynx-files
Terminal=false
StartupNotify=true
Categories=System;FileManager;
EOF
chmod 0644 /usr/share/applications/yazi.desktop

# ---------------------------------------------------------------------------
# System-wide GTK look: dark Adwaita, Papirus icons, Noto Sans and the Lucide
# based Zynx icons shipped in hicolor/scalable/apps.
# ---------------------------------------------------------------------------
install -d -m 0755 /etc/gtk-3.0 /etc/gtk-4.0
for gtkdir in /etc/gtk-3.0 /etc/gtk-4.0; do
    cat > "$gtkdir/settings.ini" <<'EOF'
[Settings]
gtk-theme-name=Adwaita-dark
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Noto Sans 10
gtk-cursor-theme-name=Adwaita
gtk-application-prefer-dark-theme=1
EOF
    chmod 0644 "$gtkdir/settings.ini"
done

# Keep the application launcher to the approved desktop apps only:
# Firefox, terminal (foot), Files (yazi), Celluloid and the update helper.
for entry in /usr/share/applications/*.desktop; do
    [[ -f "$entry" ]] || continue
    case "${entry##*/}" in
        firefox.desktop|foot.desktop|yazi.desktop|io.github.celluloid_player.Celluloid.desktop|zynx-update.desktop)
            continue
            ;;
    esac
    grep -qE '^(NoDisplay|Hidden)=true' "$entry" || \
        printf '\nNoDisplay=true\n' >> "$entry"
done

# ---------------------------------------------------------------------------
# Enable [multilib] in the medium and installed system's pacman configuration.
# ---------------------------------------------------------------------------
if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
    if grep -q '^#\[multilib\]' /etc/pacman.conf; then
        sed -i 's/^#\[multilib\]/[multilib]/' /etc/pacman.conf
    else
        printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' >> /etc/pacman.conf
    fi
fi
sed -i '/^\[multilib\]/{n;s/^#Include/Include/}' /etc/pacman.conf

# ---------------------------------------------------------------------------
# Services
# ---------------------------------------------------------------------------
systemctl enable NetworkManager.service
systemctl enable bluetooth.service
systemctl enable getty@tty1.service
systemctl enable ufw.service
systemctl enable avahi-daemon.service
systemctl enable cups.socket
systemctl enable systemd-timesyncd.service
systemctl enable fstrim.timer
systemctl enable upower.service
systemctl disable sshd.service >/dev/null 2>&1 || true
systemctl disable systemd-networkd.service >/dev/null 2>&1 || true
systemctl disable iwd.service >/dev/null 2>&1 || true
systemctl set-default graphical.target

# ---------------------------------------------------------------------------
# Per-user services for the installed Niri session.
#
# `systemctl --user` cannot be used inside mkarchiso (there is no user manager
# for the build chroot), so enable the units globally.  The user manager that
# starts with the tty1 login then starts them for the new user automatically.
# ---------------------------------------------------------------------------
for unit in pipewire.socket pipewire-pulse.socket wireplumber.service; do
    if systemctl --global enable "$unit" >/dev/null 2>&1; then
        log "Enabled user unit for all users: $unit"
    else
        log "User unit is not available (skipped): $unit"
    fi
done

# ---------------------------------------------------------------------------
# GNOME Keyring (secret service) for console logins.
# ---------------------------------------------------------------------------
if [[ -f /etc/pam.d/login ]] && ! grep -q 'pam_gnome_keyring.so' /etc/pam.d/login; then
    cat >> /etc/pam.d/login <<'EOF'

# Zynx: secret service for the tty1 Niri session.
auth       optional     pam_gnome_keyring.so
session    optional     pam_gnome_keyring.so auto_start
EOF
    log "Enabled GNOME Keyring PAM hooks in /etc/pam.d/login"
fi

# Firewall defaults: deny incoming, allow outgoing.
ufw --force reset >/dev/null 2>&1 || true
ufw default deny incoming >/dev/null 2>&1 || true
ufw default allow outgoing >/dev/null 2>&1 || true
ufw --force enable >/dev/null 2>&1 || true
if [ -f /etc/ufw/ufw.conf ]; then
    sed -i 's/^ENABLED=.*/ENABLED=yes/' /etc/ufw/ufw.conf
else
    printf 'ENABLED=yes\n' > /etc/ufw/ufw.conf
fi

# ---------------------------------------------------------------------------
# Initramfs: regenerate it after the overlay configuration is in place.
# ---------------------------------------------------------------------------
log "Generating the initramfs"
mkinitcpio -P

# ---------------------------------------------------------------------------
# Small cleanups
# ---------------------------------------------------------------------------
rm -f /etc/machine-id
systemd-machine-id-setup >/dev/null 2>&1 || true
fc-cache -f >/dev/null 2>&1 || true
update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
gtk-update-icon-cache -q /usr/share/icons/hicolor >/dev/null 2>&1 || true

log "done"
