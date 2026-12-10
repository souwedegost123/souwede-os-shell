#!/usr/bin/env bash
set -euo pipefail

USER_HOME="${SUDO_USER:+$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6)}"
[[ -n "$USER_HOME" ]] || USER_HOME="$HOME"

DOCS="$USER_HOME/Documents"
BUILD_ROOT="$DOCS/SouwedeOS-Builds"
BASE_ISO="${BASE_ISO:-$USER_HOME/Downloads/ubuntu-26.04.1-desktop-amd64.iso}"
ASSETS="${ASSETS:-$DOCS/SouwedeOS-Assets/souwede-assets}"
PLYMOUTH_PLUGIN="${PLYMOUTH_PLUGIN:-$BUILD_ROOT/souwede-repack-work/root/usr/lib/x86_64-linux-gnu/plymouth/script.so}"
OUT="${OUT:-$BUILD_ROOT/SouwedeOS-Ubuntu-Plymouth.iso}"

die() {
  printf '[error] %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage: repack.sh [options]

Build a stock Ubuntu live ISO with only the Souwede Plymouth theme added to
its initramfs. Ubuntu's GRUB menu, kernel arguments, and squashfs layers are
preserved from the base ISO.

Options:
  --base-iso FILE   Ubuntu ISO (default: ~/Downloads/ubuntu-26.04.1-desktop-amd64.iso)
  --assets DIR      Souwede assets directory
  --plugin FILE     Plymouth script.so from the Souwede build root
  --output FILE     Output ISO (default: ~/Documents/SouwedeOS-Builds/SouwedeOS-Ubuntu-Plymouth.iso)
  -h, --help        Show this help

Environment overrides: BASE_ISO, ASSETS, PLYMOUTH_PLUGIN, OUT.

If the downloaded Ubuntu ISO is unavailable, an existing output ISO is reused
as the base; only its initramfs is changed, and the final output is replaced
after verification succeeds.
EOF
}

while (($#)); do
  case "$1" in
    --base-iso)
      [[ $# -ge 2 ]] || die "--base-iso needs a value"
      BASE_ISO="$2"; shift 2 ;;
    --assets)
      [[ $# -ge 2 ]] || die "--assets needs a value"
      ASSETS="$2"; shift 2 ;;
    --plugin)
      [[ $# -ge 2 ]] || die "--plugin needs a value"
      PLYMOUTH_PLUGIN="$2"; shift 2 ;;
    --output)
      [[ $# -ge 2 ]] || die "--output needs a value"
      OUT="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $1 (try --help)" ;;
  esac
done

for cmd in xorriso cpio unmkinitramfs file; do
  command -v "$cmd" >/dev/null 2>&1 || die "Missing required command: $cmd"
done
if [[ ! -f "$BASE_ISO" && -f "$OUT" ]]; then
  printf '[plymouth] Ubuntu download not found; reusing the existing Plymouth ISO as base\n'
  BASE_ISO="$OUT"
fi
[[ -f "$BASE_ISO" ]] || die "Ubuntu ISO not found: $BASE_ISO (download it or set BASE_ISO)"
[[ -d "$ASSETS/plymouth/souwede" ]] || die "Souwede Plymouth theme not found under $ASSETS/plymouth"
[[ -f "$ASSETS/plymouth/souwede/souwede.plymouth" ]] \
  || die "Missing Souwede theme descriptor"
[[ -f "$PLYMOUTH_PLUGIN" ]] || die "Plymouth script plugin not found: $PLYMOUTH_PLUGIN"
[[ "$(basename "$(dirname "$ASSETS/plymouth/souwede/souwede.plymouth")")" == souwede ]] \
  || die "Theme descriptor must be in a directory named souwede"
[[ "$(grep -c '^ModuleName=script$' "$ASSETS/plymouth/souwede/souwede.plymouth")" -eq 1 ]] \
  || die "Souwede theme must use the Plymouth script module"

mkdir -p "$(dirname "$OUT")"

TMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/souwede-plymouth.XXXXXX")
TMP_ISO="$OUT.tmp.$$"
cleanup() {
  rm -rf -- "$TMP_DIR"
  rm -f -- "$TMP_ISO"
}
trap cleanup EXIT

BASE_INITRD="$TMP_DIR/base-initrd"
BASE_TREE="$TMP_DIR/base-tree"
NEW_INITRD="$TMP_DIR/initrd"
mkdir -p "$BASE_TREE"

printf '[plymouth] Extracting Ubuntu initramfs\n'
xorriso -osirrox on -indev "$BASE_ISO" \
  -extract /casper/initrd "$BASE_INITRD"
unmkinitramfs "$BASE_INITRD" "$BASE_TREE"
[[ -f "$BASE_TREE/scripts/casper" ]] \
  || die "Base initramfs does not contain Ubuntu Casper boot scripts"
for lib in libply-splash-core.so.5 libply.so.5 libply-splash-graphics.so.5; do
  [[ -e "$BASE_TREE/usr/lib/x86_64-linux-gnu/$lib" ]] \
    || die "Ubuntu initramfs is missing Plymouth dependency $lib"
done

mkdir -p "$BASE_TREE/usr/share/plymouth/themes" \
  "$BASE_TREE/usr/lib/x86_64-linux-gnu/plymouth" \
  "$BASE_TREE/etc/plymouth"
rm -f -- \
  "$BASE_TREE/usr/share/plymouth/themes/souwede/background.png" \
  "$BASE_TREE/usr/share/plymouth/themes/souwede/bullet.png" \
  "$BASE_TREE/usr/share/plymouth/themes/souwede/dot0.png" \
  "$BASE_TREE/usr/share/plymouth/themes/souwede/dot1.png" \
  "$BASE_TREE/usr/share/plymouth/themes/souwede/dot2.png" \
  "$BASE_TREE/usr/share/plymouth/themes/souwede/dot3.png"
cp -a "$ASSETS/plymouth/souwede" "$BASE_TREE/usr/share/plymouth/themes/"
install -m 0644 "$PLYMOUTH_PLUGIN" \
  "$BASE_TREE/usr/lib/x86_64-linux-gnu/plymouth/script.so"
ln -sfn /usr/share/plymouth/themes/souwede/souwede.plymouth \
  "$BASE_TREE/usr/share/plymouth/themes/default.plymouth"
cat > "$BASE_TREE/etc/plymouth/plymouthd.conf" <<'EOF'
[Daemon]
Theme=souwede
ShowDelay=0
EOF

(
  cd "$BASE_TREE"
  find . -print0 | cpio --null --create --format=newc --owner=0:0 --quiet
) > "$NEW_INITRD"

VERIFY_TREE="$TMP_DIR/verified-tree"
mkdir -p "$VERIFY_TREE"
unmkinitramfs "$NEW_INITRD" "$VERIFY_TREE"
[[ -f "$VERIFY_TREE/scripts/casper" ]] \
  || die "Patched initramfs lost Ubuntu Casper boot scripts"
[[ -f "$VERIFY_TREE/usr/share/plymouth/themes/souwede/souwede.plymouth" ]] \
  || die "Patched initramfs is missing the Souwede theme"
[[ -f "$VERIFY_TREE/usr/lib/x86_64-linux-gnu/plymouth/script.so" ]] \
  || die "Patched initramfs is missing the Plymouth script module"
[[ "$(readlink "$VERIFY_TREE/usr/share/plymouth/themes/default.plymouth")" \
  == /usr/share/plymouth/themes/souwede/souwede.plymouth ]] \
  || die "Patched initramfs does not select the Souwede theme"
grep -Fxq 'Theme=souwede' "$VERIFY_TREE/etc/plymouth/plymouthd.conf" \
  || die "Patched initramfs does not configure the Souwede theme"

printf '[plymouth] Rebuilding ISO without changing Ubuntu GRUB or system layers\n'
xorriso -indev "$BASE_ISO" -outdev "$TMP_ISO" \
  -rm /casper/initrd -- -map "$NEW_INITRD" /casper/initrd \
  -boot_image any replay -commit
[[ -s "$TMP_ISO" ]] || die "xorriso did not create an output ISO"

for grub_cfg in /boot/grub/grub.cfg /boot/grub/loopback.cfg; do
  expected="$TMP_DIR/$(basename "$grub_cfg").expected"
  actual="$TMP_DIR/$(basename "$grub_cfg").actual"
  xorriso -osirrox on -indev "$BASE_ISO" -extract "$grub_cfg" "$expected"
  xorriso -osirrox on -indev "$TMP_ISO" -extract "$grub_cfg" "$actual"
  cmp -s "$expected" "$actual" || die "Ubuntu GRUB config changed: $grub_cfg"
done

file "$TMP_ISO" | grep -q 'bootable' || die "Output is not recognized as a bootable ISO"
mv -f -- "$TMP_ISO" "$OUT"
if [[ -n "${SUDO_UID:-}" ]]; then
  chown "$SUDO_UID:${SUDO_GID:-$SUDO_UID}" "$OUT"
fi
printf '[plymouth] Done: %s\n' "$OUT"
