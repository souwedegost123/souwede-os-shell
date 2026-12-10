import QtQuick

Item {
    id: root
    property int shape: 2
    property int toShape: shape
    property int fromShape: shape
    property real morphProgress: 1
    property color color: "white"
    property real implicitSize: 48
    property real size: implicitSize
    property int animationDuration: 300
    property var animationEasing: Easing.Bezier
    property bool animated: true
    property real cRotation: 0
    property real lRotation: 0
    property real thisLRotation: 0
    property bool containsIcon: false
    property bool springSettled: true
    property int morphAnimRotation: 60
    property real morphScale: 0.14
    property real rotateAnimDuration: 4666
    property real stiffness: 180
    property real dampingRatio: 0.6
    property real visibilityThreshold: 0.075

    implicitWidth: implicitSize
    implicitHeight: implicitSize
    width: implicitWidth
    height: implicitHeight

    function beginBatchUpdate() {}
    function endBatchUpdate() {}
    function spring(t) { return [1, 0]; }

    Rectangle {
        id: rect
        anchors.fill: parent
        radius: {
            const s = root.toShape;
            if ([2,22,23,19,5,6,7,8,9,14,16,0,21].includes(s)) return width / 2;
            if ([10,12].includes(s)) return width * 0.18;
            if ([15].includes(s)) return width * 0.28;
            return width * 0.12;
        }
        color: root.color
        rotation: root.shape === 10 ? 45 : (root.shape === 18 ? 12 : 0)
        antialiasing: true
        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    RotationAnimator on rotation {
        running: root.animated
        from: 0; to: 360
        loops: Animation.Infinite
        duration: 6000
    }
}
