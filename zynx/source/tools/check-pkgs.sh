#!/usr/bin/env bash
for p in niri yazi foot fuzzel swaybg celluloid firefox xdg-desktop-portal-gtk polkit 7zip ffmpeg gst-plugins-good gvfs udisks2; do
  printf '%-28s ' "$p"
  pacman -Si "$p" 2>/dev/null | awk -F': ' '/^Version/{print $2; found=1} END{if(!found) print "MISSING"}'
done
