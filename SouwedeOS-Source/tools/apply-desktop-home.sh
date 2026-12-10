#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
SKELETON="$SOURCE_ROOT/souwede-cubic-overlay/skel/.config"
SHELL_SOURCE="$SKELETON/quickshell/sidebar"
CONFIG_SOURCE="$SKELETON/caelestia/shell.json"
SHELL_DEST="$HOME/.config/quickshell/sidebar"
CONFIG_DEST="$HOME/.config/caelestia/shell.json"
BACKGROUND_SOURCE="$SHELL_SOURCE/modules/background/Background.qml"
HOME_SOURCE="$SHELL_SOURCE/modules/background/DesktopHome.qml"
WALLPAPER_SOURCE="$SHELL_SOURCE/assets/wallpaper.webp"
BACKGROUND_DEST="$SHELL_DEST/modules/background/Background.qml"
HOME_DEST="$SHELL_DEST/modules/background/DesktopHome.qml"
WALLPAPER_DEST="$SHELL_DEST/assets/wallpaper.webp"

for source in "$BACKGROUND_SOURCE" "$HOME_SOURCE" "$WALLPAPER_SOURCE" "$CONFIG_SOURCE"; do
    if [[ ! -f "$source" ]]; then
        printf 'Required source file not found: %s\n' "$source" >&2
        exit 1
    fi
done

if ! command -v python3 >/dev/null 2>&1; then
    echo "Python 3 is required to safely merge shell.json." >&2
    exit 1
fi

if [[ -f "$CONFIG_DEST" ]]; then
    python3 - "$CONFIG_DEST" <<'PY'
import json
import sys
from pathlib import Path

try:
    config = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
except (OSError, json.JSONDecodeError) as error:
    raise SystemExit(f"Cannot read existing shell settings: {error}")
if not isinstance(config, dict):
    raise SystemExit("Existing shell settings must contain a JSON object.")
PY
fi

BACKUP_ROOT="$HOME/.local/state/souwede-desktop-home/backups"
mkdir -p "$SHELL_DEST/modules/background" "$SHELL_DEST/assets" "$(dirname -- "$CONFIG_DEST")"
mkdir -p "$BACKUP_ROOT"
BACKUP_DIR="$BACKUP_ROOT/$(date +%Y%m%d-%H%M%S)-$$"
mkdir "$BACKUP_DIR"

backup_file() {
    local file="$1"
    local name="$2"
    if [[ -f "$file" ]]; then
        cp -a -- "$file" "$BACKUP_DIR/$name"
    fi
}

backup_file "$BACKGROUND_DEST" "Background.qml"
backup_file "$HOME_DEST" "DesktopHome.qml"
backup_file "$CONFIG_DEST" "shell.json"

install -m 0644 -- "$BACKGROUND_SOURCE" "$BACKGROUND_DEST"
install -m 0644 -- "$HOME_SOURCE" "$HOME_DEST"
if [[ ! -e "$WALLPAPER_DEST" ]]; then
    install -m 0644 -- "$WALLPAPER_SOURCE" "$WALLPAPER_DEST"
fi

python3 - "$CONFIG_DEST" <<'PY'
import json
import os
import sys
import tempfile
from pathlib import Path

path = Path(sys.argv[1])
config = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
if not isinstance(config, dict):
    raise SystemExit("Shell settings must contain a JSON object.")
background = config.setdefault("background", {})
clock = background.setdefault("desktopClock", {})
clock.update({"enabled": True, "position": "top-left"})
visualiser = background.setdefault("visualiser", {})
visualiser.update({
    "autoHide": False,
    "blur": False,
    "enabled": True,
    "rounding": 1.4,
    "spacing": 1.2,
})

fd, temp_path = tempfile.mkstemp(prefix=".shell.json.", dir=path.parent, text=True)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as output:
        json.dump(config, output, indent=4)
        output.write("\n")
    os.replace(temp_path, path)
except BaseException:
    try:
        os.unlink(temp_path)
    except FileNotFoundError:
        pass
    raise
PY

printf 'Desktop layout installed in %s\n' "$SHELL_DEST"
printf 'Shell settings updated in %s\n' "$CONFIG_DEST"
printf 'Backups saved in %s\n' "$BACKUP_DIR"
echo "The shell watches QML files for changes; if it does not reload, restart Quickshell in your session."
