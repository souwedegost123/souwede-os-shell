pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.State
import qs.components
import qs.services

Item {
    id: root

    required property Item wallpaper
    required property real absX
    required property real absY

    readonly property bool blurEnabled: !RuntimeState.gameMode

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    Component.onCompleted: Weather.reload()

    Item {
        anchors.fill: parent

        Loader {
            asynchronous: true
            anchors.fill: parent
            active: root.blurEnabled
            sourceComponent: MultiEffect {
                source: ShaderEffectSource {
                    sourceItem: root.wallpaper
                    sourceRect: Qt.rect(root.absX, root.absY, root.width, root.height)
                }
                maskSource: bg
                maskEnabled: true
                blurEnabled: true
                blur: 1
                blurMax: 64
                autoPaddingEnabled: false
            }
        }

        StyledRect {
            id: bg
            anchors.fill: parent
            radius: Tokens.rounding.extraLarge * 1.5
            color: Colours.palette.m3surfaceContainer
            opacity: 0.82
            layer.enabled: root.blurEnabled
        }
    }

    StyledRect {
        id: card
        anchors.centerIn: parent
        implicitWidth: content.implicitWidth + Tokens.padding.extraLarge * 2
        implicitHeight: content.implicitHeight + Tokens.padding.extraLarge * 2
        radius: Tokens.rounding.extraLarge * 1.5
        color: "transparent"

        ColumnLayout {
            id: content
            anchors.centerIn: parent
            spacing: Tokens.spacing.medium

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                MaterialIcon {
                    text: Weather.icon
                    fontStyle: Tokens.font.icon.builders.extraLarge.scale(1.4).build()
                    color: Colours.palette.m3secondary
                    animate: true
                }

                ColumnLayout {
                    spacing: -2
                    StyledText {
                        text: Weather.temp
                        font: Tokens.font.headline.builders.large.weight(Font.Bold).build()
                        color: Colours.palette.m3primary
                    }
                    StyledText {
                        text: Weather.description
                        font: Tokens.font.body.small
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }
            }

            StyledText {
                visible: Weather.city !== ""
                text: Weather.city
                font: Tokens.font.body.medium
                color: Colours.palette.m3onSurface
            }

            RowLayout {
                spacing: Tokens.spacing.medium
                RowLayout {
                    spacing: Tokens.spacing.extraSmall
                    MaterialIcon { text: "water_drop"; fontStyle: Tokens.font.icon.small; color: Colours.palette.m3tertiary }
                    StyledText { text: `${Weather.humidity}%`; font: Tokens.font.body.small; color: Colours.palette.m3onSurfaceVariant }
                }
                RowLayout {
                    spacing: Tokens.spacing.extraSmall
                    MaterialIcon { text: "air"; fontStyle: Tokens.font.icon.small; color: Colours.palette.m3tertiary }
                    StyledText { text: Weather.windSpeed ? `${Weather.windSpeed} km/h` : "--"; font: Tokens.font.body.small; color: Colours.palette.m3onSurfaceVariant }
                }
            }
        }
    }
}
