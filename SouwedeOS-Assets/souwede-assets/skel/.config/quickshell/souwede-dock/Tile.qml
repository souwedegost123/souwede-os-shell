import QtQuick
import QtQuick.Layouts

Item {
    id: tile
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool shown: true
    property int order: 0
    signal clicked()

    implicitHeight: 58

    property real appear: shown ? 1 : 0
    Behavior on appear {
        SequentialAnimation {
            PauseAnimation { duration: tile.shown ? 120 + tile.order * 55 : 0 }
            NumberAnimation { duration: 340; easing.type: Easing.OutCubic }
        }
    }
    opacity: appear
    transform: Translate { y: (1 - tile.appear) * 20 }

    onActiveChanged: pop.restart()
    SequentialAnimation {
        id: pop
        NumberAnimation { target: gl; property: "scale"; to: 1.45; duration: 110; easing.type: Easing.OutQuad }
        NumberAnimation { target: gl; property: "scale"; to: 1.0; duration: 320; easing.type: Easing.OutBack }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: 14
        color: tile.active ? Theme.dark : (ma.containsMouse ? Theme.buttonHover : Theme.tileOff)
        Behavior on color { ColorAnimation { duration: 200 } }
        scale: ma.pressed ? 0.95 : 1.0
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutBack } }

        RowLayout {
            anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
            spacing: 10
            Glyph {
                id: gl
                size: 22
                name: tile.icon
                color: tile.active ? "#12121a" : Theme.text
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: tile.title
                    elide: Text.ElideRight
                    color: tile.active ? "#12121a" : Theme.text
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                Text {
                    Layout.fillWidth: true
                    text: tile.subtitle
                    elide: Text.ElideRight
                    color: tile.active ? "#2a2a3c" : "#aab2c8"
                    font.pixelSize: 11
                }
            }
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.clicked()
    }
}
