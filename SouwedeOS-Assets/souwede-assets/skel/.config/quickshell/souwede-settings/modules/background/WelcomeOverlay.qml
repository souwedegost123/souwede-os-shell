pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.I18n
import qs.components

Item {
    id: root
    anchors.fill: parent
    z: 999
    property bool shown: true
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    scale: shown ? 1 : 0.98

    Behavior on opacity { Anim { duration: Tokens.anim.durations.normal } }
    Behavior on scale { Anim { duration: Tokens.anim.durations.normal } }

    Timer { interval: 2600; running: true; onTriggered: root.shown = false }

    Rectangle { anchors.fill: parent; color: Qt.alpha(Colours.palette.m3scrim, 0.18) }

    StyledRect {
        anchors.centerIn: parent
        implicitWidth: col.implicitWidth + Tokens.padding.extraLarge * 3
        implicitHeight: col.implicitHeight + Tokens.padding.extraLarge * 2
        radius: Tokens.rounding.extraLarge * 1.5
        color: Colours.tPalette.m3surfaceContainerHigh

        ColumnLayout {
            id: col
            anchors.centerIn: parent
            spacing: Tokens.spacing.small
            StyledText { Layout.alignment: Qt.AlignHCenter; text: Tr.tr("Welcome to Souwede OS"); font: Tokens.font.headline.builders.medium.weight(Font.Bold).build(); color: Colours.palette.m3onSurface }
            StyledText { Layout.alignment: Qt.AlignHCenter; text: Tr.tr("Your desktop is ready"); font: Tokens.font.body.large; color: Colours.palette.m3onSurfaceVariant }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: root.shown = false }
}
