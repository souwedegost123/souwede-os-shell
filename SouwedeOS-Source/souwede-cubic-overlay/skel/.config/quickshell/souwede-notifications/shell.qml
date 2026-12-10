import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: root

    ListModel { id: notifModel }

    function iconFor(kind) {
        const k = (kind || "").toLowerCase();
        if (k === "screenshot" || k === "camera") return "\uf030";
        if (k === "pin") return "\uf08d";
        if (k === "unpin") return "\uf08d";
        if (k === "wifi") return "\uf1eb";
        if (k === "bluetooth") return "\uf294";
        if (k === "volume") return "\uf028";
        if (k === "brightness") return "\uf185";
        return "\uf0f3";
    }

    function push(title, body, kind) {
        notifModel.insert(0, {
            title: String(title || "Notification"),
            body: String(body || ""),
            kind: String(kind || "info"),
            createdAt: Date.now()
        });
        while (notifModel.count > 5) notifModel.remove(notifModel.count - 1);
    }

    IpcHandler {
        target: "notify"
        function push(title: string, body: string, kind: string): void { root.push(title, body, kind); }
    }

    PanelWindow {
        id: win
        anchors { top: true; right: true }
        margins.top: 12
        margins.right: 12
        implicitWidth: 360
        implicitHeight: Math.min(600, col.implicitHeight + 8)
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "souwede-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        mask: Region { item: col }

        Column {
            id: col
            width: parent.width
            spacing: 10

            Repeater {
                model: notifModel
                delegate: Item {
                    id: card
                    required property int index
                    required property string title
                    required property string body
                    required property string kind
                    required property double createdAt
                    width: col.width
                    height: bg.height
                    opacity: 0
                    x: 24

                    Component.onCompleted: enterAnim.start()
                    ParallelAnimation {
                        id: enterAnim
                        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
                        NumberAnimation { target: card; property: "x"; to: 0; duration: 260; easing.type: Easing.OutCubic }
                    }

                    Timer {
                        interval: 3200
                        running: true
                        repeat: false
                        onTriggered: exitAnim.start()
                    }

                    function removeSelf() {
                        for (let i = 0; i < notifModel.count; i++) {
                            if (notifModel.get(i).createdAt === card.createdAt) {
                                notifModel.remove(i);
                                return;
                            }
                        }
                    }

                    ParallelAnimation {
                        id: exitAnim
                        NumberAnimation { target: card; property: "opacity"; to: 0; duration: 180; easing.type: Easing.InCubic }
                        NumberAnimation { target: card; property: "x"; to: 40; duration: 180; easing.type: Easing.InCubic }
                        onFinished: card.removeSelf()
                    }

                    Rectangle {
                        id: bg
                        width: parent.width
                        height: content.implicitHeight + 22
                        radius: 14
                        color: "#171b27"
                        border.width: 1
                        border.color: "#2f374d"

                        Rectangle {
                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                            anchors.margins: 1
                            width: 3
                            radius: 2
                            color: card.kind === "screenshot" ? "#5cc8ff"
                                 : card.kind === "pin" || card.kind === "unpin" ? "#8b7bff"
                                 : "#7ee787"
                            opacity: 0.9
                        }

                        RowLayout {
                            id: content
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12; leftMargin: 14 }
                            spacing: 12

                            Rectangle {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: 9
                                color: "#20283a"
                                border.width: 1
                                border.color: "#33405a"
                                Text {
                                    anchors.centerIn: parent
                                    text: root.iconFor(card.kind)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 14
                                    color: "#dfe5f5"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    text: card.title
                                    color: "#e6e9f5"
                                    font.pixelSize: 12
                                    font.bold: true
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    visible: card.body !== ""
                                    text: card.body
                                    color: "#95a0b8"
                                    font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: exitAnim.start()
                        }
                    }
                }
            }
        }
    }
}
