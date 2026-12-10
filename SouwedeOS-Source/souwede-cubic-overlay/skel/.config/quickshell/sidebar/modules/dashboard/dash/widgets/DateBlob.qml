import QtQuick
import qs.services
import Caelestia.Config
import qs.components

StyledRect {
    id: root
    implicitHeight: width * 0.95
    radius: height / 2
    color: Colours.palette.m3tertiaryContainer

    Column {
        anchors.centerIn: parent
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.format("ddd").toUpperCase()
            font.family: "Rubik"
            font.pixelSize: root.width * 0.2
            font.letterSpacing: 1.5
            color: Colours.palette.m3onTertiaryContainer
            opacity: 0.75
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Time.format("d")
            font.family: "Rubik"
            font.weight: Font.Bold
            font.pixelSize: root.width * 0.46
            color: Colours.palette.m3onTertiaryContainer
        }
    }

    scale: hover.hovered ? 1.05 : 1
    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    HoverHandler { id: hover }
}
