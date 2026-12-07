#!/usr/bin/env bash
# Dry-run the launcher filter from customize_airootfs.sh on the built ISO.
set -euo pipefail
ISO="$(ls -t /root/zynx-build/out/zynx-*-x86_64.iso /root/arch-amdgpu/out/zynx-*-x86_64.iso 2>/dev/null | head -1)"
bash "/mnt/c/MATEYKA/OPENCODE AI/tools/inspect-iso.sh" "$ISO" bash -c '
set -euo pipefail
T=/tmp/zynx-app-filter-test
rm -rf "$T"; mkdir -p "$T"
cp -a usr/share/applications "$T/"
for entry in "$T"/applications/*.desktop; do
    [[ -f "$entry" ]] || continue
    case "${entry##*/}" in
        firefox.desktop|foot.desktop|yazi.desktop|io.github.celluloid_player.Celluloid.desktop)
            continue ;;
    esac
    grep -qE "^(NoDisplay|Hidden)=true" "$entry" || printf "\nNoDisplay=true\n" >> "$entry"
done
echo "== remaining visible =="
for f in "$T"/applications/*.desktop; do
    grep -qE "^(NoDisplay|Hidden)=true" "$f" && continue
    echo "${f##*/}"
done
'
