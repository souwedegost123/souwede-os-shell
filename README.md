# Souwede OS Shell

The desktop environment and visual shell components for **Souwede OS**.

Souwede OS Shell is a work-in-progress Linux desktop project built around Quickshell, with custom Souwede configurations, assets, and tools for preparing and testing a Souwede OS live image.

> **Project status:** Early development. The repository contains source, assets, upstream components, and helper scripts. It is not currently a one-command installer for every Linux distribution. Read the relevant section before running any script.

## What's included

| Folder | Contents |
| --- | --- |
| `SouwedeOS-Source/` | Shell configuration source, overlay files, and helper scripts. |
| `SouwedeOS-Assets/` | Packaged desktop assets and files used when building the Souwede environment. |
| `upstream/` | Included upstream source trees, including Quickshell and Caelestia CLI. |

### Main tools

- `tools/apply-desktop-home.sh` — copies the Souwede desktop background components into an existing user configuration and updates selected Caelestia shell settings. It creates backups before replacing files.
- `tools/repack-iso.sh` — rebuilds a Souwede live ISO using an existing base ISO and the Souwede assets directory.
- `tools/souwede-boot-vm.sh` — boots an existing ISO in QEMU.
- `tools/repack.sh` — creates an Ubuntu-based ISO with the Souwede Plymouth theme.

## Before you start

- These instructions are written for Ubuntu/Debian-based Linux systems.
- Back up important files before changing your desktop configuration or building an ISO.
- Do not run scripts with `sudo` unless the instructions specifically say to.
- The full ISO workflow requires an existing compatible base ISO. This repository does not include an Ubuntu ISO.
- The shell components may depend on Quickshell, Qt 6 QML modules, Hyprland, and other desktop services. The exact dependencies depend on which component you use.

## Get the source

```bash
git clone https://github.com/souwedegost123/souwede-os-shell.git
cd souwede-os-shell
```

## Installation / trying the desktop-home changes

The included `apply-desktop-home.sh` script is a **partial configuration installer**. It installs the Souwede desktop background files; it does not install the complete Souwede shell, Quickshell, Hyprland, or all system dependencies.

It expects the source files in this repository and Python 3 on your system. Run it as your normal user, not with `sudo`:

```bash
bash SouwedeOS-Source/tools/apply-desktop-home.sh
```

The script copies these files into your home configuration:

- `Background.qml`
- `DesktopHome.qml`
- `wallpaper.webp`

It also updates selected values in `~/.config/caelestia/shell.json`. Existing destination files are backed up under:

```text
~/.local/state/souwede-desktop-home/backups/
```

If Quickshell does not reload the changed QML files automatically, restart Quickshell in your desktop session.

**Important:** This script assumes you already have the compatible Quickshell/Caelestia setup and configuration. It is not a universal installer.

## Build a Souwede OS live ISO

The ISO repack script modifies an existing bootable ISO. It is intended for an Ubuntu-based Souwede image and should be treated as an advanced build tool.

### 1. Install host tools

On Ubuntu/Debian, install the required utilities:

```bash
sudo apt update
sudo apt install xorriso squashfs-tools rsync file cpio initramfs-tools-core
```

The script also uses standard system tools such as `bash`, `mount`, `umount`, `chroot`, and `getent`.

### 2. Prepare the inputs

You need:

- A compatible base Souwede/Ubuntu live ISO.
- The assets directory at `SouwedeOS-Assets/souwede-assets/`.

### 3. Run the repack script

From the repository root, provide the paths explicitly:

```bash
sudo bash SouwedeOS-Source/tools/repack-iso.sh \
  --base-iso "/path/to/base.iso" \
  --assets "$PWD/SouwedeOS-Assets/souwede-assets" \
  --output "$HOME/SouwedeOS-repacked.iso"
```

The script requires root privileges to preserve filesystem ownership while rebuilding the SquashFS layer. It writes its working cache under `~/Documents/SouwedeOS-Builds/souwede-repack-work` by default.

Useful options:

```bash
sudo bash SouwedeOS-Source/tools/repack-iso.sh --help
```

- `--full-extract` — rebuild the cached filesystem extraction from scratch.
- `--sync-live` — copy selected live user configuration and assets into the assets tree before repacking.
- `--install-packages` — explicitly run the included package-install script inside the cached root. This is off by default.
- `--output PATH` — choose the output ISO path.
- `--no-verify` — skip the ISO boot-structure verification (not recommended).

Review the script and its package-install script before using `--install-packages`. The included live-image setup script configures a default live user and passwordless sudo; do not apply that configuration to your everyday installed system.

## Test an ISO in a virtual machine

Install QEMU:

```bash
sudo apt install qemu-system-x86
```

Then boot an ISO:

```bash
bash SouwedeOS-Source/tools/souwede-boot-vm.sh --iso "/path/to/SouwedeOS.iso"
```

The script uses KVM acceleration when available. If KVM is unavailable, you can use slower software emulation:

```bash
bash SouwedeOS-Source/tools/souwede-boot-vm.sh --tcg --iso "/path/to/SouwedeOS.iso"
```

The VM script allocates 3 GB of RAM and 4 virtual CPUs.

## Plymouth-only ISO helper

`tools/repack.sh` is a separate helper that adds the Souwede Plymouth theme to an Ubuntu live ISO's initramfs. It does not install the full Souwede desktop environment.

See its options with:

```bash
bash SouwedeOS-Source/tools/repack.sh --help
```

It requires `xorriso`, `cpio`, `unmkinitramfs`, `file`, a compatible Ubuntu ISO, the Souwede Plymouth assets, and the Plymouth script plugin from the build environment.

## Repository layout

```text
.
├── README.md
├── SouwedeOS-Assets/
│   └── souwede-assets/
├── SouwedeOS-Source/
│   ├── tools/
│   └── souwede-cubic-overlay/
└── upstream/
    ├── caelestia-cli/
    └── quickshell/
```

## Credits and licenses

Souwede OS includes and builds on third-party open-source projects. Their names, source files, and license notices remain with their respective projects. In particular, this repository includes upstream Quickshell and Caelestia CLI source trees, as well as other bundled components and assets.

Check the `LICENSE` and `NOTICE` files located alongside each component before redistributing or modifying that component. Do not assume that all files in this repository are covered by one single license. Souwede-specific licensing and attribution details will be documented as the project develops.

- Quickshell: https://github.com/quickshell-mirror/quickshell
- Caelestia CLI: https://github.com/caelestia-dots/cli

## Contributing

Issues, bug reports, and contributions are welcome. Before submitting a change:

1. Describe what you changed and why.
2. Test the affected shell component or build script where possible.
3. Keep upstream license and attribution files with their original components.
4. Do not commit personal files, credentials, access tokens, or generated ISO images.

## Disclaimer

Souwede OS Shell is provided as development software. Features, dependencies, installation steps, and build scripts may change. Use it at your own risk, and test ISO builds in a virtual machine before installing or using them on physical hardware.
