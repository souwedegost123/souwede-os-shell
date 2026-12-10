#!/usr/bin/env bash
set -euo pipefail

ISO="${ISO:-}"
QEMU="/usr/bin/qemu-system-x86_64"
USE_TCG=0

while (($#)); do
  case "$1" in
    --tcg) USE_TCG=1; shift ;;
    --iso)
      [[ $# -ge 2 ]] || { echo "--iso needs a path" >&2; exit 1; }
      ISO="$2"; shift 2 ;;
    -h|--help)
      echo "Usage: $0 [--tcg] [--iso PATH]"
      echo "  default  Boot with KVM acceleration (fast; asks sudo if needed)"
      echo "  --tcg    Boot with software emulation (slow fallback)"
      echo "  --iso    Boot a specific ISO instead of auto-detecting"
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

if [ -z "$ISO" ]; then
  for candidate in \
    "$HOME/Documents/SouwedeOS-Builds/SouwedeOS-Ubuntu-Plymouth.iso" \
    "$HOME/Documents/SouwedeOS-Builds/SouwedeOS-repacked.iso" \
    "$HOME/Documents/SouwedeOS-Source/souwede-cubic-overlay/souwedeos.iso" \
    "$HOME/Documents/SouwedeOS-Source/souwede-cubic-overlay/ubuntu-26.04.1-2026.11.29-desktop-amd64.iso"; do
    if [ -f "$candidate" ]; then
      ISO="$candidate"
      break
    fi
  done
fi

if [ ! -f "$ISO" ]; then
  echo "ISO not found. Pass one explicitly with: $0 --iso /path/to/souwede.iso" >&2
  exit 1
fi

echo "Booting ISO: $ISO"

mkdir -p /tmp/opencode

CPU_MODEL="max"
if [ "$USE_TCG" -eq 0 ] && [ -w /dev/kvm ]; then
  CPU_MODEL="host"
fi

QEMU_ARGS=(
  -name "Souwede OS Live"
  -machine q35
  -cpu "$CPU_MODEL"
  -m 3072
  -smp 4
  -cdrom "$ISO"
  -boot order=d,menu=on
  -netdev user,id=net0
  -device virtio-net-pci,netdev=net0
  -device virtio-gpu-pci
  -device virtio-keyboard-pci
  -device virtio-mouse-pci
  -object rng-random,filename=/dev/urandom,id=rng0
  -device virtio-rng-pci,rng=rng0
  -audiodev pa,id=sound0
  -device ich9-intel-hda
  -device hda-duplex,audiodev=sound0
  -rtc base=localtime
  -display gtk,gl=on
)

if [ "$USE_TCG" -eq 1 ]; then
  echo "Acceleration: TCG software emulation (slow)"
  QEMU_ARGS=(-accel tcg,thread=multi "${QEMU_ARGS[@]}")
  exec "$QEMU" "${QEMU_ARGS[@]}"
fi

if [ -w /dev/kvm ]; then
  echo "Acceleration: KVM (fast)"
  QEMU_ARGS=(-accel kvm "${QEMU_ARGS[@]}")
  exec "$QEMU" "${QEMU_ARGS[@]}"
fi

echo "Acceleration: KVM via sudo (password required)..."
exec sudo -E env \
  HOME="$HOME" \
  USER="$(id -un)" \
  LOGNAME="$(id -un)" \
  DISPLAY="${DISPLAY:-:0}" \
  WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}" \
  XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/1000}" \
  XDG_SESSION_TYPE="${XDG_SESSION_TYPE:-wayland}" \
  XAUTHORITY="${XAUTHORITY:-/run/user/1000/.mutter-Xwaylandauth.1I3HZ3}" \
  DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/1000/bus}" \
  GDK_BACKEND=x11 \
  "$QEMU" -accel kvm "${QEMU_ARGS[@]}"
