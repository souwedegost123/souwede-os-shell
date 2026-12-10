import QtQuick

// Animated circular gauge.
Item {
    id: ring
    property real value: 0          // 0..1
    property string label: ""
    property string text: ""
    property bool shown: true
    property int order: 0

    implicitWidth: 78
    implicitHeight: 100

    property real display: value
    Behavior on display { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    onDisplayChanged: cv.requestPaint()

    property real appear: shown ? 1 : 0
    Behavior on appear {
        SequentialAnimation {
            PauseAnimation { duration: ring.shown ? 200 + ring.order * 90 : 0 }
            NumberAnimation { duration: 420; easing.type: Easing.OutBack }
        }
    }
    opacity: Math.min(1, appear)
    scale: 0.7 + 0.3 * Math.min(1.1, appear)

    Canvas {
        id: cv
        width: 72; height: 72
        anchors.horizontalCenter: parent.horizontalCenter
        antialiasing: true
        onPaint: {
            const c = getContext("2d");
            c.reset();
            c.lineWidth = 8;
            c.lineCap = "round";
            c.strokeStyle = Theme.pillSoft;
            c.beginPath(); c.arc(36, 36, 30, 0, Math.PI * 2); c.stroke();
            c.strokeStyle = ring.display > 0.85 ? Theme.warn : Theme.dark;
            c.beginPath();
            c.arc(36, 36, 30, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.004, ring.display));
            c.stroke();
        }
        Text {
            anchors.centerIn: parent
            text: ring.text
            color: Theme.text
            font.pixelSize: 15
            font.weight: Font.Bold
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 80
        text: ring.label
        color: Theme.text
        font.pixelSize: 12
        font.weight: Font.Medium
    }
}
