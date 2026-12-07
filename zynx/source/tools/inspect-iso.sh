#!/usr/bin/env bash
# Inspect a built ISO: mount the ISO and the squashfs, then run a command
# inside the mounted root.  Usage: inspect-iso.sh <iso> [find-args...]
set -euo pipefail
ISO="${1:?iso}"
shift || true
ISO_MNT=/tmp/zynx-iso-inspect
SFS_MNT=/tmp/zynx-sfs-inspect
for m in "$SFS_MNT" "$ISO_MNT"; do
    if mountpoint -q "$m" 2>/dev/null; then umount "$m" 2>/dev/null || true; fi
done
rm -rf "$ISO_MNT" "$SFS_MNT"
mkdir -p "$ISO_MNT" "$SFS_MNT"
LOOP="$(losetup -f --show -r "$ISO")"
cleanup() {
    umount "$SFS_MNT" 2>/dev/null || true
    umount "$ISO_MNT" 2>/dev/null || true
    losetup -d "$LOOP" 2>/dev/null || true
    rmdir "$SFS_MNT" "$ISO_MNT" 2>/dev/null || true
}
trap cleanup EXIT
mount -t iso9660 -o ro "$LOOP" "$ISO_MNT"
mount -t squashfs -o loop,ro "$ISO_MNT/arch/x86_64/airootfs.sfs" "$SFS_MNT"
cd "$SFS_MNT"
"$@"
