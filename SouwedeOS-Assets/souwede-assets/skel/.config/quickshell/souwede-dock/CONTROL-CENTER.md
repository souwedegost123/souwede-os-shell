# Control Center Customization

Edit the control center in `~/.config/quickshell/souwede-dock/shell.qml`.

## Quick settings (top of shell.qml)

Look for the `CONTROL CENTER - EDIT THESE` section:

- `ccWidth` - panel width (default `348`)
- `ccTopMargin` - distance from top of screen (default `80`)
- `ccBottomMargin` - distance from bottom / above dock (default `82`)
- `ccRightMargin` - `0` makes it flush to right screen edge; increase to float it
- `ccRadius` - left corner roundness (default `24`)
- `ccPadding` - inner padding (default `14`)
- `ccSpacing` - spacing between sections (default `12`)
- `ccBorderWidth` - border thickness (default `1`)
- `ccBackground` - background color (default `Theme.pillSoft`)
- `ccBorderColor` - border color
- `ccSlideDuration` - open/close animation ms (default `260`)

## Layout/content

Search for `CONTROL CENTER` in `shell.qml` to find the panel. Inside it:

- **Toggles grid**: the `GridLayout` with `Tile` items (Wi-Fi, Bluetooth, Airplane, Dark, DND, Lock).
- **Stats**: the `Ring` components (CPU/RAM/Temp).
- **Media**: the bottom `Rectangle` with artwork/title/controls.

## After editing

Restart the dock:

```bash
pkill -f "qs -c souwede-dock"
env QS_ICON_THEME=Papirus qs -c souwede-dock &
```
