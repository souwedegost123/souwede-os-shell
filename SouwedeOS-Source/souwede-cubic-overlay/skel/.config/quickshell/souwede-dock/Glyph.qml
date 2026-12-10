import QtQuick
import QtQuick.Effects
import Quickshell

// A symbolic icon from the icon theme, tinted to any colour.
Item {
    id: g
    property string name: ""
    property color color: Theme.text
    property int size: 20

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    property bool isFile: name.startsWith("/") || name.startsWith("file://")

    Image {
        id: img
        anchors.fill: parent
        visible: !g.isFile
        smooth: true
        sourceSize: Qt.size(g.size * 2, g.size * 2)
        source: g.isFile ? "" : Quickshell.iconPath(g.name, "image-missing")
    }
    MultiEffect {
        visible: !g.isFile
        anchors.fill: parent
        source: img
        brightness: 1.0
        colorization: 1.0
        colorizationColor: g.color
        Behavior on colorizationColor { ColorAnimation { duration: 160 } }
    }

    Image {
        visible: g.isFile
        anchors.fill: parent
        smooth: true
        sourceSize: Qt.size(g.size * 2, g.size * 2)
        source: g.isFile ? (g.name.startsWith("file://") ? g.name : "file://" + g.name) : ""
    }
}
