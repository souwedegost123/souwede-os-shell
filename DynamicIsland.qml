import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

ApplicationWindow {
    id: root
    width: 960
    height: 160
    visible: true
    color: "#0b1020"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnBottomHint | Qt.Tool

    property int activeIndex: 0

    readonly property color navyBg: "#0b1020"
    readonly property color panelBg: "#11182a"
    readonly property color borderCol: "#1e3a8a"
    readonly property color accentIce: "#7dd3fc"
    readonly property color accentRoyal: "#3b82f6"
    readonly property color mutedBlue: "#475569"
    readonly property color textMain: "#e2e8f0"
    readonly property color textDim: "#94a3b8"

    // Floating pill island centered at bottom (expands with content)
    Rectangle {
        id: island
        width: 640
        height: Math.max(128, islandContent.implicitHeight + 28)
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 24
        radius: 64
        color: root.navyBg
        border.color: root.borderCol
        border.width: 1.5
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutQuad } }

        // Soft outer glow
        Rectangle {
            anchors.fill: parent
            anchors.margins: -16
            radius: 80
            color: "#1e3a8a"
            opacity: 0.06
        }

        Column {
            id: islandContent
            anchors.centerIn: parent
            spacing: 14

            // Navigation bar
            Row {
                id: navRow
                spacing: 12
                anchors.horizontalCenter: parent.horizontalCenter

                Repeater {
                    model: 4
                    delegate: Item {
                        width: 44
                        height: 44

                        property string iconText: ["👤", "⚙️", "🎵", "☀️"][index]
                        property string label: ["Profile", "System", "Media", "Weather"][index]

                        // Active highlight ring
                        Rectangle {
                            width: root.activeIndex === index ? 46 : 0
                            height: root.activeIndex === index ? 46 : 0
                            radius: 23
                            color: root.accentIce
                            opacity: root.activeIndex === index ? 0.14 : 0
                            anchors.centerIn: parent
                            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutQuad } }
                            Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutQuad } }
                            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutQuad } }
                        }

                        // Icon button
                        MouseArea {
                            id: btn
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.activeIndex = index
                            onEntered: if (root.activeIndex !== index) glow.opacity = 0.12
                            onExited: glow.opacity = 0
                        }

                        // Icon circle
                        Rectangle {
                            id: glow
                            width: root.activeIndex === index ? 34 : 30
                            height: root.activeIndex === index ? 34 : 30
                            radius: root.activeIndex === index ? 17 : 15
                            color: root.activeIndex === index ? root.accentIce : root.mutedBlue
                            opacity: root.activeIndex === index ? 1 : 0.45
                            anchors.centerIn: parent
                            Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutQuad } }
                            Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutQuad } }
                            Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutQuad } }
                            Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutQuad } }
                        }

                        Text {
                            text: iconText
                            anchors.centerIn: parent
                            font.pointSize: 16
                            color: root.activeIndex === index ? "#0b1020" : root.textDim
                            Behavior on color { ColorAnimation { duration: 240 } }
                        }

                        Text {
                            text: label
                            anchors.top: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            topMargin: 4
                            font.pointSize: 8
                            color: root.activeIndex === index ? root.accentIce : root.textDim
                            opacity: root.activeIndex === index ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                        }
                    }
                }
            }

            // Content panel (expands with selection)
            Item {
                id: contentHost
                width: 560
                implicitHeight: contentLoader.item ? contentLoader.item.implicitHeight : 0

                Loader {
                    id: contentLoader
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width

                    readonly var panels = [
                        Qt.createComponent("ProfileContent.qml"),
                        Qt.createComponent("SystemContent.qml"),
                        Qt.createComponent("MediaContent.qml"),
                        Qt.createComponent("WeatherContent.qml")
                    ]

                    Binding {
                        target: contentLoader
                        property: "sourceComponent"
                        value: contentLoader.panels[root.activeIndex]
                    }
                }
            }
        }
    }

    // Fade in on startup
    Component.onCompleted: island.opacity = 1
}
