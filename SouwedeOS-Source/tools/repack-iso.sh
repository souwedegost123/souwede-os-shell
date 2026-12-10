#!/usr/bin/env bash
set -euo pipefail

# Fast, no-Cubic repack for Souwede OS.
# Reuses the current ISO as the base, updates one squashfs layer from the
# clean Souwede assets tree, and writes a new bootable ISO with xorriso.

USER_HOME="${SUDO_USER:+$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6)}"
[[ -n "$USER_HOME" ]] || USER_HOME="$HOME"
USER_UID="${SUDO_UID:-$(id -u)}"
USER_GID="${SUDO_GID:-$(id -g)}"

DOCS="$USER_HOME/Documents"
SOURCE="$DOCS/SouwedeOS-Source"
ASSET_ROOT="$DOCS/SouwedeOS-Assets"
BUILD_ROOT="$DOCS/SouwedeOS-Builds"

BASE_ISO="${BASE_ISO:-$SOURCE/souwede-cubic-overlay/souwedeos.iso}"
ASSETS="${ASSETS:-$ASSET_ROOT/souwede-assets}"
WORK="${WORK:-$BUILD_ROOT/souwede-repack-work}"
OUT="${OUT:-$BUILD_ROOT/SouwedeOS-repacked.iso}"
LAYER="${LAYER:-minimal.squashfs}"
COMP_LEVEL="${COMP_LEVEL:-1}"
JOBS="${JOBS:-$(nproc)}"

FULL=0
SYNC_LIVE=0
INSTALL_PACKAGES=0
NO_VERIFY=0
APT_SOURCE="${APT_SOURCE:-/etc/apt/sources.list.d/avengemedia-ubuntu-danklinux-resolute.sources}"
NEW_INITRD=""
INITRD_REBUILT=0
PLYMOUTH_THEME=""

MOUNTS=()

log()  { printf '\033[1;36m[repack]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; exit 1; }

need() {
  command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1"
}

usage() {
  cat <<'EOF'
Usage: repack-iso.sh [options]

Fast repack of Souwede OS without Cubic or live-build.
Run with sudo so squashfs ownership is preserved: sudo ./repack-iso.sh

If ~/Documents/SouwedeOS-Assets/souwede-assets/plymouth exists, its theme is installed as the
default Plymouth boot theme and the initramfs is rebuilt automatically.

Options:
  --sync-live          Copy current live Souwede configs/icons/QML into the
                       assets tree before repacking.
  --install-packages   Run apply-souwede.sh inside the cached root (apt).
                       Off by default; no packages are installed otherwise.
  --full-extract       Re-extract the ISO layer and squashfs root from scratch.
  --layer NAME         Squashfs layer to modify (default: minimal.squashfs).
                       Souwede files currently live in minimal.squashfs.
  --assets DIR         Assets directory (default: ~/Documents/SouwedeOS-Assets/souwede-assets).
  --base-iso FILE      Base ISO (default: Cubic-built SouwedeOS ISO).
  --work DIR           Cache/work directory (default: ~/Documents/SouwedeOS-Builds/souwede-repack-work).
  --output FILE        Output ISO path.
  --comp-level N       gzip compression level, 1-9 (default: 1, fastest).
  --jobs N             mksquashfs processors.
  --no-verify          Skip ISO boot-structure verification.
  -h, --help           Show this help.

Environment overrides also work: BASE_ISO, ASSETS, WORK, OUT, LAYER,
COMP_LEVEL, JOBS, APT_SOURCE.

Typical fast repack after editing files in souwede-assets:
  sudo ./repack-iso.sh

Typical repack after editing the running Souwede session:
  sudo ./repack-iso.sh --sync-live
EOF
}

while (($#)); do
  case "$1" in
    --sync-live) SYNC_LIVE=1; shift ;;
    --install-packages) INSTALL_PACKAGES=1; shift ;;
    --full-extract) FULL=1; shift ;;
    --no-verify) NO_VERIFY=1; shift ;;
    --layer)
      [[ $# -ge 2 ]] || die "--layer needs a value"
      LAYER="$2"; shift 2 ;;
    --assets)
      [[ $# -ge 2 ]] || die "--assets needs a value"
      ASSETS="$2"; shift 2 ;;
    --base-iso)
      [[ $# -ge 2 ]] || die "--base-iso needs a value"
      BASE_ISO="$2"; shift 2 ;;
    --work)
      [[ $# -ge 2 ]] || die "--work needs a value"
      WORK="$2"; shift 2 ;;
    --output)
      [[ $# -ge 2 ]] || die "--output needs a value"
      OUT="$2"; shift 2 ;;
    --comp-level)
      [[ $# -ge 2 ]] || die "--comp-level needs a value"
      COMP_LEVEL="$2"; shift 2 ;;
    --jobs)
      [[ $# -ge 2 ]] || die "--jobs needs a value"
      JOBS="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $1 (try --help)" ;;
  esac
done

if [[ $EUID -ne 0 ]]; then
  die "Run this script as root: sudo $0 $*"
fi

need xorriso
need unsquashfs
need mksquashfs
need rsync
need file
need cpio
need unmkinitramfs
need lsinitramfs

if [[ ! -f "$BASE_ISO" ]]; then
  for candidate in \
    "$SOURCE/souwede-cubic-overlay/souwedeos.iso" \
    "$SOURCE/souwede-cubic-overlay/ubuntu-26.04.1-2026.11.29-desktop-amd64.iso"; do
    if [[ -f "$candidate" ]]; then
      BASE_ISO="$candidate"
      break
    fi
  done
fi
[[ -f "$BASE_ISO" ]] || die "Base ISO not found: $BASE_ISO"
[[ -d "$ASSETS" ]] || die "Assets directory not found: $ASSETS"
[[ "$COMP_LEVEL" =~ ^[0-9]$ ]] || die "Compression level must be 0-9"
[[ "$JOBS" =~ ^[0-9]+$ ]] || die "Jobs must be a number"

LAYERS_DIR="$WORK/layers"
ROOT="$WORK/root"
ROOT_READY="$WORK/root.ready"
OUT_DIR="$WORK/out"
LAYER_FILE="$LAYERS_DIR/$LAYER"
NEW_LAYER="$OUT_DIR/$LAYER"

mkdir -p "$LAYERS_DIR" "$ROOT" "$OUT_DIR" "$(dirname "$OUT")"

cleanup_mounts() {
  local i
  for ((i=${#MOUNTS[@]}-1; i>=0; i--)); do
    umount -lf "${MOUNTS[i]}" >/dev/null 2>&1 || true
  done
  MOUNTS=()
}
trap cleanup_mounts EXIT

bind_root_mounts() {
  local mp
  for mp in dev dev/pts proc sys sys/firmware/efi/efivars; do
    [[ -e "/$mp" ]] || continue
    [[ -e "$ROOT/$mp" ]] || mkdir -p "$ROOT/$mp"
    mount --bind "/$mp" "$ROOT/$mp"
    MOUNTS+=("$ROOT/$mp")
  done
}

sync_live() {
  log "Syncing live Souwede files into assets"
  local d
  for d in quickshell caelestia hypr souwede; do
    if [[ -d "$USER_HOME/.config/$d" ]]; then
      mkdir -p "$ASSETS/skel/.config/$d"
      rsync -a "$USER_HOME/.config/$d/" "$ASSETS/skel/.config/$d/"
    fi
  done

  if [[ -d "$USER_HOME/.local/share/icons/Fluent-Souwede-Blue" ]]; then
    mkdir -p "$ASSETS/skel/.local/share/icons/Fluent-Souwede-Blue"
    rsync -a "$USER_HOME/.local/share/icons/Fluent-Souwede-Blue/" \
      "$ASSETS/skel/.local/share/icons/Fluent-Souwede-Blue/"
  fi

  if [[ -d "$USER_HOME/.local/lib/qt6/qml" ]]; then
    mkdir -p "$ASSETS/skel/.local/lib/qt6/qml"
    rsync -a "$USER_HOME/.local/lib/qt6/qml/" "$ASSETS/skel/.local/lib/qt6/qml/"
  fi

  if [[ -d /usr/lib/x86_64-linux-gnu/qt6/qml/Caelestia ]]; then
    mkdir -p "$ASSETS/qml/Caelestia"
    rsync -a /usr/lib/x86_64-linux-gnu/qt6/qml/Caelestia/ \
      "$ASSETS/qml/Caelestia/"
    chown -R "$USER_UID:$USER_GID" "$ASSETS/qml/Caelestia"
  fi

  if [[ -f /usr/local/bin/caelestia ]]; then
    mkdir -p "$ASSETS/bin"
    install -m 0755 /usr/local/bin/caelestia "$ASSETS/bin/caelestia"
    chown "$USER_UID:$USER_GID" "$ASSETS/bin/caelestia"
  fi

  local pydir
  pydir=$(find /usr/local/lib -maxdepth 1 -type d -name 'python3.*' 2>/dev/null | sort -V | tail -1 || true)
  if [[ -n "$pydir" && -d "$pydir/dist-packages/caelestia" ]]; then
    mkdir -p "$ASSETS/python"
    rsync -a --exclude='__pycache__' "$pydir/dist-packages/caelestia/" \
      "$ASSETS/python/caelestia/"
    rsync -a "$pydir"/dist-packages/caelestia-*.dist-info \
      "$ASSETS/python/" 2>/dev/null || true
    chown -R "$USER_UID:$USER_GID" "$ASSETS/python/caelestia" \
      "$ASSETS"/python/caelestia-*.dist-info 2>/dev/null || true
  fi

  if [[ -d "$ASSET_ROOT/souwede-pixel-ui/wallpapers" ]]; then
    mkdir -p "$ASSETS/skel/Pictures/Wallpapers"
    rsync -a "$ASSET_ROOT/souwede-pixel-ui/wallpapers/" \
      "$ASSETS/skel/Pictures/Wallpapers/"
  fi

  if [[ -d "$ASSET_ROOT/souwede-pixel-ui/plymouth" ]]; then
    mkdir -p "$ASSETS/plymouth"
    rsync -a "$ASSET_ROOT/souwede-pixel-ui/plymouth/" \
      "$ASSETS/plymouth/"
  fi
}

extract_layer() {
  if (( FULL )) || [[ ! -s "$LAYER_FILE" ]]; then
    log "Extracting /casper/$LAYER from base ISO"
    rm -f "$LAYER_FILE"
    xorriso -indev "$BASE_ISO" -osirrox on \
      -extract_single "/casper/$LAYER" "$LAYER_FILE"
  else
    log "Using cached layer: $LAYER_FILE"
  fi
  file "$LAYER_FILE" | grep -q 'Squashfs filesystem' \
    || die "Extracted layer is not squashfs: $LAYER_FILE"
}

extract_root() {
  local cached_layer=""
  [[ -f "$ROOT_READY" ]] && cached_layer=$(<"$ROOT_READY")
  if (( FULL )) || [[ "$cached_layer" != "$LAYER" || ! -d "$ROOT/home/souwede/.config/quickshell" ]]; then
    log "Unsquashing $LAYER into cache root (first run only)"
    rm -rf "$ROOT" "$ROOT_READY"
    mkdir -p "$ROOT"
    unsquashfs -f -d "$ROOT" "$LAYER_FILE"
    echo "$LAYER" > "$ROOT_READY"
  else
    log "Using cached root: $ROOT"
  fi
}

install_packages() {
  log "Installing packages from apply-souwede.sh (explicitly requested)"

  local overlay="$ROOT/opt/souwede-overlay"
  mkdir -p "$overlay"
  rsync -a "$ASSETS/" "$overlay/"

  if [[ -f "$APT_SOURCE" ]]; then
    install -Dm0644 "$APT_SOURCE" \
      "$ROOT/etc/apt/sources.list.d/avengemedia-ubuntu-danklinux-resolute.sources"
  else
    warn "APT source not found on host: $APT_SOURCE"
  fi
  rm -f "$ROOT/etc/apt/sources.list.d/cdrom.sources"

  cp -L /etc/resolv.conf "$ROOT/etc/resolv.conf" || true

  bind_root_mounts

  chroot "$ROOT" /usr/bin/env DEBIAN_FRONTEND=noninteractive \
    /bin/bash -lc '/opt/souwede-overlay/apply-souwede.sh'

  cleanup_mounts
}

apply_assets() {
  log "Applying Souwede assets into cached root"

  [[ -f "$ROOT/usr/lib/systemd/system/multi-user.target" ]] \
    || die "Systemd multi-user target is missing from cached root"
  mkdir -p "$ROOT/etc/systemd/system"
  ln -sfn /usr/lib/systemd/system/multi-user.target \
    "$ROOT/etc/systemd/system/default.target"

  if [[ -d "$ASSETS/skel" ]]; then
    mkdir -p "$ROOT/home/souwede"
    rsync -a "$ASSETS/skel/" "$ROOT/home/souwede/"
    chown -R 1000:1000 "$ROOT/home/souwede"
  fi
  cat > "$ROOT/home/souwede/.bash_profile" <<'EOF'
if [ -f "$HOME/.profile" ]; then
  . "$HOME/.profile"
fi
EOF
  chown 1000:1000 "$ROOT/home/souwede/.bash_profile"

  if [[ -d "$ASSETS/qml/Caelestia" ]]; then
    mkdir -p "$ROOT/usr/lib/x86_64-linux-gnu/qt6/qml/Caelestia"
    rsync -a "$ASSETS/qml/Caelestia/" \
      "$ROOT/usr/lib/x86_64-linux-gnu/qt6/qml/Caelestia/"
    chown -R 0:0 "$ROOT/usr/lib/x86_64-linux-gnu/qt6/qml/Caelestia"
  fi

  if [[ -f "$ASSETS/bin/caelestia" ]]; then
    install -Dm0755 "$ASSETS/bin/caelestia" "$ROOT/usr/local/bin/caelestia"
    chown 0:0 "$ROOT/usr/local/bin/caelestia"
  fi

  local pydir
  pydir=$(find "$ROOT/usr/local/lib" -maxdepth 1 -type d -name 'python3.*' 2>/dev/null | sort -V | tail -1 || true)
  if [[ -n "$pydir" && -d "$ASSETS/python/caelestia" ]]; then
    mkdir -p "$pydir/dist-packages"
    rsync -a --exclude='__pycache__' "$ASSETS/python/caelestia/" \
      "$pydir/dist-packages/caelestia/"
    rsync -a "$ASSETS/python"/caelestia-*.dist-info \
      "$pydir/dist-packages/" 2>/dev/null || true
    chown -R 0:0 "$pydir/dist-packages/caelestia" \
      "$pydir"/dist-packages/caelestia-*.dist-info 2>/dev/null || true
  fi
}

apply_plymouth() {
  [[ -d "$ASSETS/plymouth" ]] || return 0

  local theme_file theme
  theme_file=$(find "$ASSETS/plymouth" -maxdepth 2 -type f -name '*.plymouth' -print -quit)
  [[ -n "$theme_file" ]] || die "No .plymouth theme file found in $ASSETS/plymouth"
  theme=$(basename "$(dirname "$theme_file")")
  [[ "$(basename "$theme_file")" == "$theme.plymouth" ]] \
    || die "Plymouth theme file must be named $theme.plymouth: $theme_file"
  PLYMOUTH_THEME="$theme"

  log "Installing Plymouth theme from $ASSETS/plymouth"
  mkdir -p "$ROOT/usr/share/plymouth/themes"
  rsync -a "$ASSETS/plymouth/" "$ROOT/usr/share/plymouth/themes/"
  chown -R 0:0 "$ROOT/usr/share/plymouth/themes"

  [[ -x "$ROOT/usr/sbin/update-alternatives" || -x "$ROOT/usr/bin/update-alternatives" ]] \
    || die "update-alternatives is missing from cached root"
  bind_root_mounts
  chroot "$ROOT" /usr/bin/env \
    PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    update-alternatives --install \
    /usr/share/plymouth/themes/default.plymouth default.plymouth \
    "/usr/share/plymouth/themes/$theme/$theme.plymouth" 200
  chroot "$ROOT" /usr/bin/env \
    PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    update-alternatives --set default.plymouth \
    "/usr/share/plymouth/themes/$theme/$theme.plymouth"
  cleanup_mounts

  mkdir -p "$ROOT/etc/alternatives"
  ln -sfn "/usr/share/plymouth/themes/$theme/$theme.plymouth" \
    "$ROOT/etc/alternatives/default.plymouth"

  mkdir -p "$ROOT/etc/plymouth"
  cat > "$ROOT/etc/plymouth/plymouthd.conf" <<EOF
[Daemon]
Theme=$theme
ShowDelay=0
EOF
  chmod 0644 "$ROOT/etc/plymouth/plymouthd.conf"
  chown 0:0 "$ROOT/etc/plymouth/plymouthd.conf"
  log "Plymouth theme selected: $theme"
}

rebuild_initrd() {
  [[ -n "$PLYMOUTH_THEME" ]] || return 0

  log "Rebuilding initramfs with Casper and the $PLYMOUTH_THEME Plymouth theme"
  local kver
  kver=$(basename "$(readlink -f "$ROOT/boot/vmlinuz")" 2>/dev/null | sed 's/^vmlinuz-//' || true)
  if [[ -z "$kver" || ! -d "$ROOT/lib/modules/$kver" ]]; then
    kver=$(find "$ROOT/lib/modules" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' 2>/dev/null | sort -V | tail -1)
  fi
  [[ -n "$kver" ]] || die "Cannot determine kernel version for initramfs rebuild"

  NEW_INITRD="$OUT_DIR/initrd.gz"
  local base_initrd="$OUT_DIR/base-initrd.gz"
  local base_stage="$OUT_DIR/base-initrd"
  local merged_stage="$OUT_DIR/merged-initrd"
  local generated_initrd="$ROOT/tmp/souwede-initrd.gz"
  local final_initrd="$OUT_DIR/final-initrd.gz"
  mkdir -p "$ROOT/tmp"
  rm -f "$NEW_INITRD" "$base_initrd" "$generated_initrd" "$final_initrd"
  rm -rf "$base_stage" "$merged_stage"
  xorriso -indev "$BASE_ISO" -osirrox on \
    -extract_single /casper/initrd.gz "$base_initrd"
  unmkinitramfs "$base_initrd" "$base_stage"
  [[ -f "$base_stage/scripts/casper" && -f "$base_stage/etc/casper.conf" ]] \
    || die "Base initramfs does not contain Casper boot scripts"

  bind_root_mounts
  chroot "$ROOT" /usr/bin/env DEBIAN_FRONTEND=noninteractive \
    /usr/sbin/mkinitramfs -c gzip -o /tmp/souwede-initrd.gz "$kver"
  [[ -s "$generated_initrd" ]] || die "mkinitramfs did not produce an initramfs"
  cleanup_mounts

  unmkinitramfs "$generated_initrd" "$merged_stage"
  [[ -f "$merged_stage/init" ]] || die "Could not unpack generated initramfs"
  mkdir -p "$merged_stage/scripts" "$merged_stage/etc"
  cp -a "$base_stage"/scripts/casper* "$merged_stage/scripts/"
  cp -a "$base_stage/etc/casper.conf" "$merged_stage/etc/casper.conf"

  (
    cd "$merged_stage"
    find . -print0 | cpio --null --create --format=newc --owner=0:0 --quiet
  ) > "$final_initrd"
  mv -f "$final_initrd" "$NEW_INITRD"
  rm -f "$generated_initrd"

  file "$NEW_INITRD" | grep -q 'ASCII cpio' \
    || die "Rebuilt initramfs has unexpected format: $(file "$NEW_INITRD")"
  lsinitramfs "$NEW_INITRD" | grep -Fxq 'scripts/casper' \
    || die "Rebuilt initramfs is missing Casper boot scripts"
  lsinitramfs "$NEW_INITRD" | grep -Fxq \
    "usr/share/plymouth/themes/$PLYMOUTH_THEME/$PLYMOUTH_THEME.plymouth" \
    || die "Rebuilt initramfs is missing the selected Plymouth theme"
  lsinitramfs "$NEW_INITRD" | grep -Fxq \
    "usr/lib/x86_64-linux-gnu/plymouth/script.so" \
    || die "Rebuilt initramfs is missing the Plymouth script module"

  INITRD_REBUILT=1
  log "New initramfs: $NEW_INITRD"
}

rebuild_squashfs() {
  log "Rebuilding $LAYER with gzip level $COMP_LEVEL using $JOBS processors"
  rm -f "$NEW_LAYER"
  mksquashfs "$ROOT" "$NEW_LAYER" \
    -noappend -no-progress -no-exports \
    -comp gzip -Xcompression-level "$COMP_LEVEL" \
    -processors "$JOBS" -b 128K
  file "$NEW_LAYER" | grep -q 'Squashfs filesystem' \
    || die "Rebuilt squashfs is invalid: $NEW_LAYER"
}

rebuild_iso() {
  log "Rebuilding bootable ISO: $OUT"
  local grub_cfg="$SOURCE/souwede-cubic-overlay/custom-disk/boot/grub/grub.cfg"
  local loopback_cfg="$SOURCE/souwede-cubic-overlay/custom-disk/boot/grub/loopback.cfg"
  [[ -f "$grub_cfg" ]] || die "Missing GRUB config: $grub_cfg"
  [[ -f "$loopback_cfg" ]] || die "Missing loopback GRUB config: $loopback_cfg"
  grep -Eq 'linux[[:space:]]+/casper/vmlinuz[^#]*boot=casper' "$grub_cfg" \
    || die "Boot GRUB config is missing boot=casper"
  grep -Eq 'linux[[:space:]]+/casper/vmlinuz[^#]*boot=casper' "$loopback_cfg" \
    || die "Loopback GRUB config is missing boot=casper"
  rm -f "$OUT"

  local xorriso_args=(-indev "$BASE_ISO" -outdev "$OUT")
  if (( INITRD_REBUILT )) && [[ -s "$NEW_INITRD" ]]; then
    xorriso_args+=(-rm /casper/initrd.gz -- -map "$NEW_INITRD" /casper/initrd.gz)
  fi
  xorriso_args+=(
    -rm "/casper/$LAYER" -- -map "$NEW_LAYER" "/casper/$LAYER"
    -- -map "$grub_cfg" /boot/grub/grub.cfg
    -- -map "$loopback_cfg" /boot/grub/loopback.cfg
    -boot_image any replay -commit
  )
  xorriso "${xorriso_args[@]}"
  [[ -s "$OUT" ]] || die "Output ISO was not created"
}

verify() {
  (( NO_VERIFY )) && { log "Verification skipped"; return; }
  log "Verifying output ISO"
  file "$OUT"
  xorriso -indev "$OUT" -find /casper -name "$LAYER" >/dev/null
  if (( INITRD_REBUILT )); then
    xorriso -indev "$OUT" -find /casper -name initrd.gz >/dev/null
  fi
  local verified_grub_cfg="$OUT_DIR/verified-grub.cfg"
  local verified_loopback_cfg="$OUT_DIR/verified-loopback.cfg"
  rm -f "$verified_grub_cfg" "$verified_loopback_cfg"
  xorriso -indev "$OUT" -osirrox on \
    -extract /boot/grub/grub.cfg "$verified_grub_cfg"
  xorriso -indev "$OUT" -osirrox on \
    -extract /boot/grub/loopback.cfg "$verified_loopback_cfg"
  grep -Eq 'linux[[:space:]]+/casper/vmlinuz[^#]*boot=casper' "$verified_grub_cfg" \
    || die "Boot GRUB config is missing boot=casper"
  grep -Eq 'linux[[:space:]]+/casper/vmlinuz[^#]*boot=casper' "$verified_loopback_cfg" \
    || die "Loopback GRUB config is missing boot=casper"
  rm -f "$verified_grub_cfg" "$verified_loopback_cfg"
  isoinfo -i "$OUT" -R -l 2>/dev/null | grep -F "/casper/$LAYER" >/dev/null \
    || warn "isoinfo did not list /casper/$LAYER; xorriso check passed"
  md5sum "$OUT" > "$OUT.md5"
  log "Checksum written to $OUT.md5"
  chown "$USER_UID:$USER_GID" "$OUT" "$OUT.md5" 2>/dev/null || true
}

if (( SYNC_LIVE )); then
  sync_live
fi

extract_layer
extract_root

if (( INSTALL_PACKAGES )); then
  install_packages
fi

apply_assets
apply_plymouth
rebuild_initrd
rebuild_squashfs
rebuild_iso
verify
chown "$USER_UID:$USER_GID" "$OUT" "$OUT.md5" 2>/dev/null || true

log "Done."
log "ISO: $OUT"
log "Size: $(du -h "$OUT" | cut -f1)"
log "Boot test: bash $SOURCE/tools/souwede-boot-vm.sh"
