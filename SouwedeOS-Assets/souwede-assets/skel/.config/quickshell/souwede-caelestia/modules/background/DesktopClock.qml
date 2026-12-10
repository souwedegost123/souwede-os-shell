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
    readonly property real scale: Config.background.desktopClock.scale

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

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
            spacing: Tokens.spacing.small

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Time.format("dddd")
                font: Tokens.font.body.builders.large.weight(Font.Medium).build()
                color: Colours.palette.m3onSurfaceVariant
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Tokens.spacing.extraSmall

                StyledText {
                    text: Time.hourStr
                    font: Tokens.font.clock.size(Tokens.font.headline.medium.pointSize * 3.2 * root.scale).weight(Font.Bold).build()
                    color: Colours.palette.m3primary
                }
                StyledText {
                    text: ":"
                    font: Tokens.font.clock.size(Tokens.font.headline.medium.pointSize * 2.8 * root.scale).build()
                    color: Colours.palette.m3onSurfaceVariant
                    opacity: 0.7
                    Layout.topMargin: -Tokens.padding.large * root.scale
                }
                StyledText {
                    text: Time.minuteStr
                    font: Tokens.font.clock.size(Tokens.font.headline.medium.pointSize * 3.2 * root.scale).weight(Font.Bold).build()
                    color: Colours.palette.m3secondary
                }
            }

            StyledRect {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: dateRow.implicitWidth + Tokens.padding.large * 2
                implicitHeight: dateRow.implicitHeight + Tokens.padding.small * 2
                radius: Tokens.rounding.full
                color: Colours.tPalette.m3primaryContainer

                RowLayout {
                    id: dateRow
                    anchors.centerIn: parent
                    spacing: Tokens.spacing.small
                    MaterialIcon {
                        text: "calendar_month"
                        fontStyle: Tokens.font.icon.small
                        color: Colours.palette.m3onPrimaryContainer
                    }
                    StyledText {
                        text: Time.format("MMMM d")
                        font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
                        color: Colours.palette.m3onPrimaryContainer
                    }
                }
            }
        }
    }
}
