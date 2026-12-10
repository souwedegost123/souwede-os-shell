import QtQuick

Item {
    id: root
    property int shape: 2
    property int toShape: shape
    property int fromShape: shape
    property real morphProgress: 1
    property color color: "white"
    property real implicitSize: 48
    property int animationDuration: 300
    property var animationEasing: Easing.Bezier
    implicitWidth: implicitSize
    implicitHeight: implicitSize

    Rectangle {
        id: rect
        anchors.fill: parent
        radius: {
            const s = root.shape;
            if ([2,22,23,19,5,6,7,8,9,14,16,0].includes(s)) return width / 2;
            if ([10,12].includes(s)) return width * 0.18;
            return width * 0.12;
        }
        color: root.color
        rotation: root.shape === 10 ? 45 : (root.shape === 18 ? 12 : 0)
        antialiasing: true
        Behavior on radius { NumberAnimation { duration: root.animationDuration; easing.type: Easing.Bezier } }
        Behavior on rotation { NumberAnimation { duration: root.animationDuration; easing.type: Easing.Bezier } }
        Behavior on color { ColorAnimation { duration: 150 } }
    }
}
