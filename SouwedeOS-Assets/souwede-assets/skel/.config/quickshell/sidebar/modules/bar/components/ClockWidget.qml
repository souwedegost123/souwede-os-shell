import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: 6

    StyledRect {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 24
        implicitHeight: 2
        radius: 1
        color: Colours.palette.m3outlineVariant
        opacity: 0.6
    }

    StyledRect {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 56
        implicitHeight: 56
        radius: 28
        color: Colours.palette.m3tertiaryContainer

        Column {
            anchors.centerIn: parent
            spacing: -2
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Time.format("ddd").toUpperCase()
                font.pixelSize: 10
                font.letterSpacing: 0.5
                color: Colours.palette.m3onTertiaryContainer
                opacity: 0.75
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Time.format("d")
                font.pixelSize: 20
                font.weight: Font.Bold
                color: Colours.palette.m3onTertiaryContainer
            }
        }
    }

    StyledRect {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 56
        implicitHeight: 72
        radius: 18
        color: Colours.palette.m3primaryContainer

        Column {
            anchors.centerIn: parent
            spacing: -6
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Time.hourStr
                font.pixelSize: 26
                font.weight: Font.Bold
                color: Colours.palette.m3onPrimaryContainer
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Time.minuteStr
                font.pixelSize: 26
                font.weight: Font.Bold
                color: Qt.alpha(Colours.palette.m3onPrimaryContainer, 0.55)
            }
        }
    }
}
