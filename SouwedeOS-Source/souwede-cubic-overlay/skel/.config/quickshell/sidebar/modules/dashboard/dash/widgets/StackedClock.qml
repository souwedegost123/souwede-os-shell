import QtQuick
import qs.services
import Caelestia.Config
import qs.components

StyledRect {
    id: root
    implicitHeight: width * 1.25
    radius: width * 0.36
    color: Colours.palette.m3primaryContainer

    Column {
        anchors.centerIn: parent
        spacing: -root.width * 0.12
        Repeater {
            model: [Time.hourStr, Time.minuteStr]
            delegate: StyledText {
                required property string modelData
                required property int index
                anchors.horizontalCenter: parent.horizontalCenter
                text: modelData
                font.family: "Rubik"
                font.weight: Font.Bold
                font.pixelSize: root.width * 0.56
                color: index === 0 ? Colours.palette.m3onPrimaryContainer : Qt.alpha(Colours.palette.m3onPrimaryContainer, 0.55)
            }
        }
    }

    scale: hover.hovered ? 1.04 : 1
    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    HoverHandler { id: hover }
}
