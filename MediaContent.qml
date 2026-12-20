import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Item {
    id: panel
    readonly var theme = {
        navyBg: "#0b1020",
        panelBg: "#11182a",
        borderCol: "#1e3a8a",
        accentIce: "#7dd3fc",
        accentRoyal: "#3b82f6",
        mutedBlue: "#475569",
        textMain: "#e2e8f0",
        textDim: "#94a3b8"
    }
    implicitWidth: 560
    implicitHeight: 140

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: theme.panelBg
        border.color: theme.borderCol
        border.width: 1
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        Component.onCompleted: opacity = 1
    }

    Column {
        anchors.centerIn: parent
        spacing: 10

        Text {
            text: "Now Playing"
            font.pointSize: 17
            font.bold: true
            color: theme.textMain
        }

        Row {
            spacing: 14
            Rectangle {
                width: 48
                height: 48
                radius: 10
                color: theme.mutedBlue
                Text {
                    anchors.centerIn: parent
                    text: "♪"
                    font.pointSize: 20
                    color: theme.textDim
                }
            }
            Column {
                Text {
                    text: "Midnight Drive"
                    font.pointSize: 13
                    font.bold: true
                    color: theme.textMain
                    elide: Text.ElideRight
                }
                Text {
                    text: "Synthwave Artist"
                    font.pointSize: 10
                    color: theme.textDim
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 6
            radius: 3
            color: "#1e293b"
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Repeater {
                    model: 24
                    delegate: Rectangle {
                        width: 4
                        height: 6
                        radius: 2
                        color: index < 10 ? theme.accentRoyal : theme.mutedBlue
                        opacity: index < 10 ? 1 : 0.3
                    }
                }
            }
        }
    }
}
