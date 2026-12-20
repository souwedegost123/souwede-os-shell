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
    implicitHeight: 150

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
            text: "System"
            font.pointSize: 17
            font.bold: true
            color: theme.textMain
        }

        Row {
            spacing: 24
            Column {
                alignment: Qt.AlignHCenter
                Text { text: "CPU"; font.pointSize: 10; color: theme.textDim }
                Text { text: "12%"; font.pointSize: 15; font.bold: true; color: theme.accentIce }
            }
            Column {
                alignment: Qt.AlignHCenter
                Text { text: "MEM"; font.pointSize: 10; color: theme.textDim }
                Text { text: "3.1 GB"; font.pointSize: 15; font.bold: true; color: theme.accentIce }
            }
            Column {
                alignment: Qt.AlignHCenter
                Text { text: "DISK"; font.pointSize: 10; color: theme.textDim }
                Text { text: "64%"; font.pointSize: 15; font.bold: true; color: theme.accentIce }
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
                    model: 20
                    delegate: Rectangle {
                        width: 4
                        height: 6
                        radius: 2
                        color: index < 3 ? theme.accentIce : theme.mutedBlue
                        opacity: index < 3 ? 1 : 0.35
                    }
                }
            }
        }
    }
}
