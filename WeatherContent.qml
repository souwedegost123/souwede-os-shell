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
    implicitHeight: 110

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
            text: "Weather"
            font.pointSize: 17
            font.bold: true
            color: theme.textMain
        }

        Row {
            spacing: 16
            Text { text: "☀️"; font.pointSize: 30 }
            Column {
                Text {
                    text: "San Francisco"
                    font.pointSize: 14
                    font.bold: true
                    color: theme.textMain
                }
                Text {
                    text: "14°C • Clear"
                    font.pointSize: 11
                    color: theme.textDim
                }
            }
        }
    }
}
