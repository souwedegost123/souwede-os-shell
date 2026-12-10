pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.services

Item {
    id: root

    property date now: new Date()
    readonly property real sideWidth: Math.min(420, width * 0.23)
    readonly property real heroSize: Math.min(height * 0.62, width * 0.36)
    readonly property var calendarCells: {
        const first = new Date(now.getFullYear(), now.getMonth(), 1);
        const offset = (first.getDay() + 6) % 7;
        const days = new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate();
        return Array.from({ length: 42 }, (_, index) => {
            const day = index - offset + 1;
            return day > 0 && day <= days ? day : "";
        });
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    ServiceRef { service: Cpu }
    ServiceRef { service: Memory }
    ServiceRef { service: Storage }

    Rectangle {
        x: (root.width - root.heroSize) / 2
        y: (root.height - root.heroSize) / 2
        width: root.heroSize
        height: root.heroSize
        radius: width * 0.28
        color: "#a84d3439"
        rotation: 8
    }

    Rectangle {
        x: (root.width - root.heroSize * 0.88) / 2
        y: (root.height - root.heroSize * 0.88) / 2
        width: root.heroSize * 0.88
        height: root.heroSize * 0.88
        radius: width * 0.24
        clip: true

        Image {
            anchors.fill: parent
            source: Quickshell.shellPath("assets/wallpaper.webp")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            radius: parent.radius
            border.width: 3
            border.color: "#d9a09a"
        }
    }

    Rectangle {
        id: clockCard
        x: Tokens.sizes.bar.innerWidth + 28
        y: 28
        width: Math.min(330, root.width * 0.22)
        height: 258
        radius: 30
        color: "#d478383d"

        Item {
            id: dial
            width: 204
            height: 204
            anchors.horizontalCenter: parent.horizontalCenter
            y: 5

            Repeater {
                model: 12

                Rectangle {
                    required property int index
                    width: 44
                    height: 44
                    radius: 22
                    x: dial.width / 2 - width / 2 + Math.cos(index * Math.PI / 6) * 67
                    y: dial.height / 2 - height / 2 + Math.sin(index * Math.PI / 6) * 67
                    color: "#8d4143"
                }
            }

            Rectangle {
                width: 144
                height: 144
                radius: 72
                anchors.centerIn: parent
                color: "#8d4143"
                border.width: 1
                border.color: "#b65b5b"

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 8
                    text: "12"
                    color: "#aa6260"
                    font.pixelSize: 25
                    font.weight: Font.Bold
                }

                Text {
                    x: 106
                    y: 60
                    text: "3"
                    color: "#aa6260"
                    font.pixelSize: 25
                    font.weight: Font.Bold
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 103
                    text: "6"
                    color: "#aa6260"
                    font.pixelSize: 25
                    font.weight: Font.Bold
                }

                Text {
                    x: 15
                    y: 60
                    text: "9"
                    color: "#aa6260"
                    font.pixelSize: 25
                    font.weight: Font.Bold
                }
            }

            Rectangle {
                width: 8
                height: 51
                x: dial.width / 2 - width / 2
                y: dial.height / 2 - height
                radius: 4
                transformOrigin: Item.Bottom
                rotation: (root.now.getHours() % 12 + root.now.getMinutes() / 60) * 30
                color: "#f4d39a"
            }

            Rectangle {
                width: 9
                height: 61
                x: dial.width / 2 - width / 2
                y: dial.height / 2 - height
                radius: 5
                transformOrigin: Item.Bottom
                rotation: root.now.getMinutes() * 6
                color: "#ffc4bc"
            }

            Rectangle {
                width: 14
                height: 14
                radius: 7
                anchors.centerIn: parent
                color: "#ffc4bc"
            }
        }

        Rectangle {
            x: 18
            y: 220
            width: 90
            height: 27
            radius: 14
            color: "#66301f22"

            Text {
                anchors.centerIn: parent
                text: Qt.formatDate(root.now, "MMM d")
                color: "#f8ded8"
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }

        Text {
            x: 120
            y: 225
            text: "Keep 'er steady!"
            color: "#f3c9c1"
            font.pixelSize: 13
        }
    }

    Rectangle {
        id: mediaCard
        x: Tokens.sizes.bar.innerWidth + 28
        y: Math.max(clockCard.y + clockCard.height + 22, root.height * 0.32)
        width: Math.min(420, root.width * 0.25)
        height: Math.min(360, root.height * 0.36)
        radius: 28
        color: "#d478383d"
        visible: root.width >= 1200 && root.height >= 800

        Column {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 14

            Row {
                spacing: 14

                Rectangle {
                    width: 78
                    height: 78
                    radius: 14
                    color: "#65311f22"
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: Players.active ? Players.getArtUrl(Players.active) : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: !!Players.active
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "♪"
                        color: "#f6c6bd"
                        font.pixelSize: 32
                        visible: !Players.active
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: mediaCard.width - 132
                    spacing: 6

                    Text {
                        width: parent.width
                        text: Players.active?.trackTitle || "Nothing playing"
                        color: "#fff0e8"
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        text: Players.active?.trackArtist || "Choose something to play"
                        color: "#e7c1bb"
                        font.pixelSize: 14
                        elide: Text.ElideRight
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: "#55f5d6cd"
            }

            Item {
                width: parent.width
                height: 72

                Text {
                    anchors.centerIn: parent
                    width: parent.width
                    text: Players.active?.trackAlbum || "Your music, right here"
                    color: "#e7c1bb"
                    font.pixelSize: 15
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 18

                Rectangle {
                    width: 42
                    height: 42
                    radius: 21
                    color: "#59301d20"
                    Text { anchors.centerIn: parent; text: "‹"; color: "#ffe1d8"; font.pixelSize: 27 }
                    MouseArea {
                        anchors.fill: parent
                        enabled: Players.active?.canGoPrevious ?? false
                        onClicked: Players.active?.previous()
                    }
                }

                Rectangle {
                    width: 52
                    height: 52
                    radius: 26
                    color: "#ffc4bc"
                    Text {
                        anchors.centerIn: parent
                        text: Players.active?.isPlaying ? "Ⅱ" : "▶"
                        color: "#6d3034"
                        font.pixelSize: 21
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: Players.active?.canTogglePlaying ?? false
                        onClicked: Players.active?.togglePlaying()
                    }
                }

                Rectangle {
                    width: 42
                    height: 42
                    radius: 21
                    color: "#59301d20"
                    Text { anchors.centerIn: parent; text: "›"; color: "#ffe1d8"; font.pixelSize: 27 }
                    MouseArea {
                        anchors.fill: parent
                        enabled: Players.active?.canGoNext ?? false
                        onClicked: Players.active?.next()
                    }
                }
            }
        }
    }

    Rectangle {
        id: weatherCard
        x: root.width - width - 28
        y: 24
        width: root.sideWidth
        height: 126
        radius: 28
        color: "#d478383d"

        Column {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 6

            Row {
                spacing: 12

                Text {
                    text: Weather.temp || "--°"
                    color: "#ffb8b2"
                    font.pixelSize: 34
                    font.weight: Font.Bold
                }

                Column {
                    spacing: 3
                    Text {
                        text: Weather.description || "Weather"
                        color: "#fff0e8"
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                    Text {
                        text: Weather.city || " "
                        color: "#e7c1bb"
                        font.pixelSize: 13
                    }
                }
            }

            Text {
                text: Weather.humidity !== undefined ? `Humidity ${Weather.humidity}%` : " "
                color: "#e7c1bb"
                font.pixelSize: 12
            }
        }
    }

    Row {
        x: root.width - width - 28
        y: weatherCard.y + weatherCard.height + 12
        spacing: 10

        StatCard {
            label: "CPU"
            value: Cpu.percentage ?? 0
            width: (root.sideWidth - 20) / 3
            accent: "#ffb8b2"
        }
        StatCard {
            label: "RAM"
            value: Memory.percentage ?? 0
            width: (root.sideWidth - 20) / 3
            accent: "#e7c1bb"
        }
        StatCard {
            label: "Disk"
            value: Storage.percentage ?? 0
            width: (root.sideWidth - 20) / 3
            accent: "#f3d28e"
        }
    }

    Rectangle {
        id: calendarCard
        x: root.width - width - 28
        y: weatherCard.y + weatherCard.height + 124
        width: Math.min(330, root.sideWidth)
        height: 214
        radius: 26
        color: "#d478383d"

        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10

            Text {
                text: Qt.formatDate(root.now, "MMMM yyyy")
                color: "#fff0e8"
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }

            Grid {
                width: parent.width
                columns: 7
                rowSpacing: 4
                columnSpacing: 2

                Repeater {
                    model: ["M", "T", "W", "T", "F", "S", "S"]
                    Text {
                        required property string modelData
                        width: (calendarCard.width - 48) / 7
                        height: 16
                        text: modelData
                        color: "#e7c1bb"
                        font.pixelSize: 11
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                Repeater {
                    model: root.calendarCells
                    Rectangle {
                        required property var modelData
                        width: (calendarCard.width - 48) / 7
                        height: 17
                        radius: 9
                        color: modelData === root.now.getDate() ? "#ffc4bc" : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData
                            color: parent.modelData === root.now.getDate() ? "#6d3034" : "#f4d8d1"
                            font.pixelSize: 11
                            font.weight: parent.modelData === root.now.getDate() ? Font.Bold : Font.Normal
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        x: root.width - width - 28
        y: calendarCard.y + calendarCard.height + 14
        width: Math.min(330, root.sideWidth)
        height: 96
        radius: 26
        color: "#a64b3439"

        Row {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 14

            Rectangle {
                width: 54
                height: 54
                radius: 27
                color: "#ffc4bc"
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    anchors.centerIn: parent
                    text: "S"
                    color: "#6d3034"
                    font.pixelSize: 24
                    font.weight: Font.Bold
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                Text { text: "Souwede OS"; color: "#fff0e8"; font.pixelSize: 15; font.weight: Font.DemiBold }
                Text { text: "Desktop workspace"; color: "#e7c1bb"; font.pixelSize: 12 }
            }
        }
    }

    Rectangle {
        x: (root.width - width) / 2
        y: root.height - height - 18
        width: 290
        height: 38
        radius: 19
        color: "#bb492f33"
        border.width: 1
        border.color: "#44ffc4bc"

        Text {
            anchors.centerIn: parent
            text: `Desktop   ·   Workspace 1   ·   ${Qt.formatTime(root.now, "hh:mm")}`
            color: "#f8ded8"
            font.pixelSize: 12
        }
    }

    component StatCard: Rectangle {
        required property string label
        required property real value
        property color accent: "#ffb8b2"

        height: 112
        radius: 22
        color: "#d478383d"

        Column {
            anchors.fill: parent
            anchors.margins: 13
            spacing: 7

            Text {
                text: Math.round(Math.max(0, Math.min(100, parent.parent.value || 0))) + "%"
                color: parent.parent.accent
                font.pixelSize: 22
                font.weight: Font.Bold
            }

            Text {
                text: parent.parent.label
                color: "#e7c1bb"
                font.pixelSize: 12
            }

            Rectangle {
                width: parent.width
                height: 4
                radius: 2
                color: "#59301d20"

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, parent.parent.parent.value / 100))
                    height: parent.height
                    radius: 2
                    color: parent.parent.parent.accent
                }
            }
        }
    }
}
