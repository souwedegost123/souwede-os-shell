import QtQuick

Item {
    id: s
    property real value: 0
    property string icon: ""
    readonly property bool pressed: ma.pressed
    signal moved(real v)

    implicitHeight: 42
    property real _drag: 0
    readonly property real shown: ma.pressed ? _drag : value

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.button

        Rectangle {
            id: fill
            height: parent.height
            width: Math.max(height, parent.width * s.shown)
            radius: height / 2
            color: Theme.dark
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            Glyph {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                size: 18
                name: s.icon
                color: "white"
            }
            Rectangle {   // knob
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 4
                height: ma.pressed ? 28 : 18
                radius: 2
                color: "white"
                Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
            }
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            visible: s.shown < 0.85
            text: Math.round(s.shown * 100)
            color: Theme.text
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function upd(x) {
            s._drag = Math.max(0, Math.min(1, x / width));
            s.moved(s._drag);
        }
        onPressed: m => upd(m.x)
        onPositionChanged: m => { if (pressed) upd(m.x) }
    }
}
