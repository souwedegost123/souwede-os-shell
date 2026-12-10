import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: btn

    property string iconName: ""
    property string tip: ""
    property bool symbolic: false
    property bool running: false
    property bool active: false
    property bool toggled: false
    property bool showBackground: true
    property real iconScale: 0.58
    property real magnify: 1.0
    property int size: 44
    property int delay: 0
    property real iconRotation: 0
    readonly property bool hovered: mouse.containsMouse

    signal clicked()
    signal rightClicked()

    function bounce() { bounceAnim.restart() }

    implicitWidth: size
    implicitHeight: size

    property real appear: 0
    property real mag: magnify
    Behavior on mag { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    property real press: mouse.pressed ? 0.88 : 1.0
    Behavior on press { NumberAnimation { duration: 90 } }

    Component.onCompleted: popIn.start()
    SequentialAnimation {
        id: popIn
        PauseAnimation { duration: btn.delay }
        NumberAnimation { target: btn; property: "appear"; to: 1; duration: 520; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
    }
    SequentialAnimation {
        id: bounceAnim
        NumberAnimation { target: bounceT; property: "y"; to: -22; duration: 180; easing.type: Easing.OutQuad }
        NumberAnimation { target: bounceT; property: "y"; to: 0; duration: 420; easing.type: Easing.OutBounce }
        NumberAnimation { target: bounceT; property: "y"; to: -10; duration: 140; easing.type: Easing.OutQuad }
        NumberAnimation { target: bounceT; property: "y"; to: 0; duration: 280; easing.type: Easing.OutBounce }
    }

    Item {
        id: body
        anchors.fill: parent
        opacity: Math.min(1, btn.appear)
        transformOrigin: Item.Bottom
        scale: Math.max(0.01, btn.appear) * btn.mag * btn.press
        transform: Translate { id: bounceT }

        Rectangle {
            id: bg
            visible: btn.showBackground
            anchors.fill: parent
            radius: height / 2
            color: btn.toggled ? Theme.dark : (mouse.containsMouse || btn.active ? Theme.buttonHover : Theme.button)
            Behavior on color { ColorAnimation { duration: 160 } }
        }

        Item {
            id: iconBox
            anchors.centerIn: parent
            width: btn.size * (btn.showBackground ? btn.iconScale : 0.92)
            height: width
            rotation: btn.iconRotation
            Behavior on rotation { NumberAnimation { duration: 360; easing.type: Easing.OutBack } }

            property bool useFileIcon: !btn.symbolic && !!btn.iconName && (btn.iconName.startsWith("/") || btn.iconName.startsWith("file://"))

            // Stable icon resolution: compute once per iconName, cache it
            property string stableIcon: ""
            function resolveIcon() {
                if (btn.symbolic || useFileIcon) { stableIcon = ""; return; }
                var n = btn.iconName || "";
                if (n === "") { stableIcon = "application-x-executable"; return; }
                var tries = [n, n.toLowerCase()];
                if (n.indexOf(".") >= 0) {
                    var tail = n.split(".").pop();
                    tries.push(tail);
                    tries.push(tail.toLowerCase());
                }
                for (var i = 0; i < tries.length; i++) {
                    var p = Quickshell.iconPath(tries[i], true);
                    if (p && p !== "") { stableIcon = tries[i]; return; }
                }
                stableIcon = n;
            }
            Component.onCompleted: resolveIcon()
            Connections {
                target: btn
                function onIconNameChanged() { iconBox.resolveIcon() }
            }
            // Retry once after startup in case icon theme wasn't ready
            Timer {
                interval: 2000
                running: !btn.symbolic && !iconBox.useFileIcon && iconBox.stableIcon !== ""
                repeat: false
                onTriggered: {
                    var n = btn.iconName || "";
                    if (n === "") return;
                    var tries = [n, n.toLowerCase()];
                    if (n.indexOf(".") >= 0) { var tail = n.split(".").pop(); tries.push(tail); tries.push(tail.toLowerCase()); }
                    for (var i = 0; i < tries.length; i++) {
                        var p = Quickshell.iconPath(tries[i], true);
                        if (p && p !== "") { iconBox.stableIcon = tries[i]; return; }
                    }
                }
            }

            IconImage {
                id: appIcon
                visible: !btn.symbolic && !iconBox.useFileIcon
                anchors.fill: parent
                asynchronous: true
                implicitSize: Math.max(32, Math.round(parent.width))
                source: iconBox.stableIcon !== "" ? Quickshell.iconPath(iconBox.stableIcon, "application-x-executable") : ""
            }

            Image {
                id: fileIcon
                visible: !btn.symbolic && iconBox.useFileIcon
                anchors.fill: parent
                smooth: true
                mipmap: true
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(Math.max(64, Math.round(width * 2)), Math.max(64, Math.round(height * 2)))
                source: iconBox.useFileIcon ? (btn.iconName.startsWith("file://") ? btn.iconName : "file://" + btn.iconName) : ""
            }

            Glyph {
                visible: btn.symbolic
                anchors.centerIn: parent
                size: parent.width * 0.72
                name: btn.iconName
                color: btn.toggled ? "#12121a" : Theme.text
            }
        }

        Rectangle {
            visible: btn.running
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height + 2
            height: 4
            radius: 2
            color: Theme.dark
            width: btn.active ? 18 : 6
            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
        }
    }

    Rectangle {
        z: 100
        visible: opacity > 0.01
        opacity: (mouse.containsMouse && btn.tip !== "") ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
        anchors.horizontalCenter: parent.horizontalCenter
        y: -height - 14 - (btn.mag - 1) * btn.size + (opacity < 1 ? 6 : 0)
        width: Math.min(tipText.implicitWidth + 22, 260)
        height: 28
        radius: 14
        color: Theme.dark
        Text {
            id: tipText
            anchors.centerIn: parent
            width: parent.width - 22
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: btn.tip
            color: "#e6e9f5"
            font.pixelSize: 12
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -20
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => m.button === Qt.RightButton ? btn.rightClicked() : btn.clicked()
    }
}
