pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import QtQuick.Layouts
import Caelestia.Components
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.components.widgets
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Wallpaper & style")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.large

        ClipRect {
            id: wallWrapper

            Layout.alignment: Qt.AlignHCenter
            implicitWidth: {
                const screen = root.nState.screen;
                return implicitHeight / screen.height * screen.width;
            }
            implicitHeight: {
                const screen = root.nState.screen;
                const cWidth = root.cappedWidth;
                return Math.min(Math.round(cWidth * 0.4), cWidth / screen.width * screen.height);
            }

            color: Colours.tPalette.m3surfaceContainer
            radius: Tokens.rounding.large

            Loader {
                anchors.centerIn: parent
                opacity: Config.background.wallpaperEnabled ? 0 : 1
                active: opacity > 0

                sourceComponent: ColumnLayout {
                    spacing: Tokens.spacing.extraSmall

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "hide_image"
                        color: Colours.palette.m3onSurfaceVariant
                        fontStyle: Tokens.font.icon.extraLarge
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Tr.tr("Wallpaper disabled")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.large
                    }
                }

                Behavior on opacity {
                    Anim {
                        type: Anim.SlowEffects
                    }
                }
            }

            WallpaperImpl {
                anchors.fill: parent
                opacity: Config.background.wallpaperEnabled ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.SlowEffects
                    }
                }
            }
        }

        ButtonRow {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.small

            IconTextButton {
                icon: "wallpaper"
                text: Tr.tr("Wallpapers")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                type: IconTextButton.Tonal
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                disabled: !Config.background.wallpaperEnabled
                onClicked: root.nState.openSubPage(1) // Wallpaper page
            }

            IconTextButton {
                icon: "palette"
                text: Tr.tr("Colours")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                type: IconTextButton.Tonal
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                onClicked: root.nState.openSubPage(3) // Colours page
            }
        }

        ToggleRow {
            first: true
            text: Tr.tr("Display wallpaper")
            checked: Config.background.wallpaperEnabled
            onToggled: {
                GlobalConfig.background.wallpaperEnabled = checked;
                Quickshell.execDetached(["sh","-c",
                    "mkdir -p ~/.config/souwede; " +
                    "if [ " + (checked ? "'1'" : "'0'") + " = '1' ]; then " +
                    "  printf 1 > ~/.config/souwede/wallpaper-enabled; " +
                    "  wp=$(cat ~/.config/souwede/wallpaper 2>/dev/null); " +
                    "  [ -z \"$wp\" ] && wp='/home/souwede/Documents/souwede-pixel-ui/wallpapers/cookie-ripple-souwede-os.jpg'; " +
                    "  pkill -x swaybg 2>/dev/null; " +
                    "  if command -v swww >/dev/null 2>&1; then swww img \"$wp\" --transition-type grow --transition-duration 1; " +
                    "  elif command -v swaybg >/dev/null 2>&1; then swaybg -i \"$wp\" -m fill >/dev/null 2>&1 & " +
                    "  elif command -v hyprctl >/dev/null 2>&1; then hyprctl hyprpaper preload \"$wp\"; hyprctl hyprpaper wallpaper ',\"$wp\"'; fi; " +
                    "else " +
                    "  printf 0 > ~/.config/souwede/wallpaper-enabled; " +
                    "  pkill -x swaybg 2>/dev/null; " +
                    "  if command -v swww >/dev/null 2>&1; then swww clear 000000; " +
                    "  elif command -v swaybg >/dev/null 2>&1; then swaybg -c '#000000' >/dev/null 2>&1 & " +
                    "  else hyprctl hyprpaper unload all 2>/dev/null; fi; " +
                    "fi"
                ]);
            }
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            last: true
            text: Tr.tr("Dynamic color")
            subtext: Tr.tr("Match colors to the current wallpaper")
            checked: Colours.scheme === "dynamic"
            onToggled: Colours.setDynamic(checked)
        }


    }
}
