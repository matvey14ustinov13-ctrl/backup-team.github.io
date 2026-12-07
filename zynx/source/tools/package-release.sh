#!/usr/bin/env bash
# Build the release archive for GitHub: ISO + checksum + English/Russian guide.
#
# GitHub limits a single release asset to 2 GiB.  The ISO alone is slightly
# above that limit with normal ZIP compression, so the archive is created as a
# single 7z file: 7z stores the already-compressed squashfs efficiently and the
# result is about 1.97 GiB, comfortably under the limit.  A split ZIP is kept
# as a fallback for environments without 7z.
#
# Run inside Arch Linux (WSL) as root:
#   bash tools/package-release.sh [ISO_PATH]
set -euo pipefail
PROJ="${PROJ:-/mnt/c/MATEYKA/OPENCODE AI}"
OUT_DIR="${OUT_DIR:-/root/zynx-release}"
ISO="${1:-}"
if [[ -z "$ISO" ]]; then
    ISO="$(ls -t /root/zynx-build/out/zynx-*-x86_64.iso \
                  /root/arch-amdgpu/out/zynx-*-x86_64.iso 2>/dev/null | head -1)"
fi
PART_SIZE="${PART_SIZE:-1900m}"
ISO_BASE=$(basename "$ISO")
ISO_DATE=$(sed -n 's/^zynx-\([0-9.]*\)-x86_64\.iso$/\1/p' <<<"$ISO_BASE")
# Do not use a variable called NAME: WSL exports NAME=<Windows host name>.
NAME="${RELEASE_NAME:-zynx-${ISO_DATE:-1.0}-release}"
LIMIT=$((2 * 1024 * 1024 * 1024))

[[ -f "$ISO" ]] || { echo "ISO not found: $ISO" >&2; exit 1; }

echo "== ISO =="
ls -l "$ISO"

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR/pkg" "$OUT_DIR/out"
PKG="$OUT_DIR/pkg"

echo "== staging files =="
cp --reflink=auto "$ISO" "$PKG/$ISO_BASE"
(cd "$PKG" && sha256sum "$ISO_BASE" > "$ISO_BASE.sha256")
cp "$PROJ/release/README.md" "$PKG/README.md"
cp "$PROJ/release/INSTALL.txt" "$PKG/INSTALL.txt"
ls -l "$PKG"

if ! command -v 7z >/dev/null 2>&1; then
    echo "== installing 7zip =="
    pacman -S --needed --noconfirm p7zip >/dev/null
fi

echo "== creating single 7z archive =="
(cd "$PKG" && 7z a -t7z -mx=9 -md=1024m -mfb=273 -ms=on -mmt="${SEVENZ_MT:-8}" \
    "$OUT_DIR/out/$NAME.7z" "$ISO_BASE" "$ISO_BASE.sha256" README.md INSTALL.txt >/dev/null)

ARCHIVE="$OUT_DIR/out/$NAME.7z"
ARCHIVE_SIZE=$(stat -c %s "$ARCHIVE")
echo "archive: $ARCHIVE ($ARCHIVE_SIZE bytes)"
if (( ARCHIVE_SIZE >= LIMIT )); then
    echo "== archive is >= 2 GiB; falling back to a split ZIP =="
    rm -f "$ARCHIVE"
    (cd "$PKG" && zip -0 -s "$PART_SIZE" -r "$OUT_DIR/out/$NAME.zip" \
        "$ISO_BASE" "$ISO_BASE.sha256" README.md INSTALL.txt >/dev/null)
fi

echo "== release files =="
ls -l "$OUT_DIR/out"
(cd "$OUT_DIR/out" && sha256sum ./* > SHA256SUMS.txt && cat SHA256SUMS.txt)

echo "== verify the 7z archive =="
if [[ -f "$ARCHIVE" ]]; then
    7z t "$ARCHIVE" | tail -3
else
    mkdir -p "$OUT_DIR/check"
    (cd "$OUT_DIR/out" && zip -s 0 "$NAME.zip" --out "$OUT_DIR/check/$NAME-full.zip" >/dev/null)
    (cd "$OUT_DIR/check" && unzip -t "$NAME-full.zip" | tail -3)
    rm -rf "$OUT_DIR/check"
fi

echo
echo "Release archive ready in $OUT_DIR/out"

