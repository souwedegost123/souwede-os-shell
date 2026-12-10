import QtQuick
import qs.services
import qs.components

StyledRect {
    id: root
    property real value: 0
    property string label: ""
    property color accent: Colours.palette.m3secondaryContainer
    property color accentText: Colours.palette.m3onSecondaryContainer
    property real shown: value
    Behavior on shown { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    onShownChanged: ring.requestPaint()

    implicitHeight: width
    radius: width / 2
    color: accent

    Canvas {
        id: ring
        anchors.fill: parent
        anchors.margins: root.width * 0.1
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const c = width / 2, r = Math.max(1, c - 3);
            ctx.lineWidth = Math.max(3, root.width * 0.09);
            ctx.lineCap = "round";
            ctx.strokeStyle = Qt.alpha(root.accentText, 0.2);
            ctx.beginPath(); ctx.arc(c, c, r, 0, Math.PI * 2); ctx.stroke();
            ctx.strokeStyle = root.accentText;
            ctx.beginPath();
            ctx.arc(c, c, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.01, Math.min(1, root.shown)));
            ctx.stroke();
        }
    }
    Column {
        anchors.centerIn: parent
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Math.round(root.shown * 100) + "%"
            font.pixelSize: root.width * 0.22
            font.weight: Font.Bold
            color: root.accentText
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            font.pixelSize: root.width * 0.13
            color: root.accentText
            opacity: 0.75
        }
    }
}
