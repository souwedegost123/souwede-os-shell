pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

Item {
    id: root

    anchors.fill: parent
    opacity: shown ? 1 : 0
    visible: opacity > 0
    scale: shown ? 1 : 0.97

    property bool shown: true

    Behavior on opacity { Anim { duration: Tokens.anim.durations.normal } }
    Behavior on scale { Anim { duration: Tokens.anim.durations.normal } }

    Timer {
        interval: 2600
        running: root.shown
        onTriggered: root.shown = false
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Colours.palette.m3scrim, 0.25)
    }

    StyledRect {
        anchors.centerIn: parent
        implicitWidth: content.implicitWidth + Tokens.padding.extraLarge * 3
        implicitHeight: content.implicitHeight + Tokens.padding.extraLarge * 2
        radius: Tokens.rounding.extraLarge * 1.8
        color: Colours.tPalette.m3surfaceContainerHigh

        ColumnLayout {
            id: content
            anchors.centerIn: parent
            spacing: Tokens.spacing.small

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("Welcome to Souwede OS")
                font: Tokens.font.headline.builders.medium.weight(Font.Bold).build()
                color: Colours.palette.m3onSurface
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Tr.tr("Your desktop is ready")
                font: Tokens.font.body.large
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.shown = false
    }
}
