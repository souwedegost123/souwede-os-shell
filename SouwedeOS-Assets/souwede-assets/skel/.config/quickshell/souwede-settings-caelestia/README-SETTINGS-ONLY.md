# Caelestia Settings App — extracted source bundle

This bundle was extracted from the `shell-main.zip` supplied by the user.

## Important compatibility note

This is the Caelestia **Nexus settings interface source**, not a standalone cross-platform settings program. It is a QML module designed to run inside Caelestia Shell/Quickshell and relies on the Caelestia Qt plugins, shared components, services, and configuration.

It is intended for Linux systems with the compatible Caelestia/Quickshell runtime. It will not run unchanged on Windows or macOS, and copying this folder alone into an arbitrary Linux desktop will not make all controls work.

## Included

- `modules/nexus/` — settings window, navigation, pages, wallpaper and style selector
- `components/` and `services/` — shared UI and service dependencies
- `plugin/` — Caelestia Qt plugin source
- `assets/` — fonts, images and runtime assets
- `shell.qml` and root `CMakeLists.txt` — upstream runtime/build entry files
- `LICENSE` — upstream license

## Integration

The upstream shell expects its normal Quickshell configuration layout and registered QML import paths. Use the upstream Caelestia Shell installation/build instructions to build and register the plugin, then launch the Nexus component from a compatible shell configuration.

This extraction is a source subset, not a tested installer. Some imported modules or configuration services may still need to be provided by the complete upstream shell. No OS-specific package manager or system settings backend has been added.

Upstream project: https://github.com/caelestia-dots/shell
