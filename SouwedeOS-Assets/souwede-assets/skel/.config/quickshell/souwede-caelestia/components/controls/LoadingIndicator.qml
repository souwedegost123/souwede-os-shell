import QtQuick
import qs.components
import qs.services

Item {
    id: root
    property bool animated: true
    property int shapeIndex: 0
    property real implicitSize: 38
    property color color: Colours.palette.m3primary
    property bool containsIcon: false
    implicitWidth: implicitSize
    implicitHeight: implicitSize

    Rectangle {
        anchors.centerIn: parent
        width: root.implicitSize
        height: root.implicitSize
        radius: width / 2
        color: "transparent"
        border.width: 3
        border.color: root.color
        opacity: 0.2
    }
    Rectangle {
        id: arc
        width: root.implicitSize
        height: root.implicitSize
        anchors.centerIn: parent
        radius: width / 2
        color: "transparent"
        border.width: 3
        border.color: root.color
        // simple spinner look by masking with two overlay rects
    }
    Rectangle {
        anchors.top: arc.top
        anchors.horizontalCenter: arc.horizontalCenter
        width: arc.width + 2
        height: arc.height / 2
        color: "transparent"
    }
    RotationAnimator on rotation {
        running: root.animated
        from: 0; to: 360
        loops: Animation.Infinite
        duration: 900
    }
}
