import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

ShellRoot {
    id: root
    property bool open: false

    function toggle() { open = !open; if (open) { search.text = ""; search.forceActiveFocus(); } }
    function openLauncher() { open = true; search.text = ""; search.forceActiveFocus(); }
    function closeLauncher() { open = false; search.text = ""; }

    readonly property var allApps: {
        const entries = DesktopEntries.applications.values || [];
        const list = [];
        for (let i = 0; i < entries.length; i++) {
            const e = entries[i];
            if (!e || e.noDisplay) continue;
            list.push(e);
        }
        list.sort((a, b) => (a.name || "").localeCompare(b.name || ""));
        return list;
    }

    readonly property var filteredApps: {
        const q = (search.text || "").trim().toLowerCase();
        if (!q) return allApps;
        return allApps.filter(e => {
            const name = (e.name || "").toLowerCase();
            const generic = (e.genericName || "").toLowerCase();
            const id = (e.id || "").toLowerCase();
            return name.indexOf(q) >= 0 || generic.indexOf(q) >= 0 || id.indexOf(q) >= 0;
        });
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle() }
        function open(): void { root.openLauncher() }
        function close(): void { root.closeLauncher() }
    }

    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        visible: root.open || bg.opacity > 0.01
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "souwede-launcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            id: bg
            anchors.fill: parent
            color: Qt.rgba(0.07, 0.07, 0.1, 0.55)
            opacity: root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; onClicked: root.closeLauncher() }

            Rectangle {
                id: panel
                anchors.centerIn: parent
                width: Math.min(parent.width - 80, 780)
                height: Math.min(parent.height - 120, 560)
                radius: 24
                color: "#f2141822"
                border.color: "#2b3145"
                border.width: 1
                opacity: root.open ? 1 : 0
                scale: root.open ? 1 : 0.98
                property real slide: root.open ? 0 : 16
                transform: Translate { y: panel.slide }
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on slide { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                // block click-through
                MouseArea { anchors.fill: parent }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 16

                    Text {
                        text: "SOUWEDE"
                        color: "#7b8198"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.letterSpacing: 3
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 50
                        radius: 14
                        color: "#1b2030"
                        border.color: search.activeFocus ? "#8b7bff" : "#30384d"
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 10
                            Text { text: "\uf002"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15; color: "#aab2c8" }
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                TextInput {
                                    id: search
                                    anchors.fill: parent
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: "#e6e9f5"
                                    selectionColor: "#8b7bff"
                                    selectedTextColor: "#12121c"
                                    font.pixelSize: 15
                                    clip: true
                                    Keys.onEscapePressed: root.closeLauncher()
                                    Keys.onReturnPressed: {
                                        if (root.filteredApps.length > 0) {
                                            root.filteredApps[0].execute();
                                            root.closeLauncher();
                                        }
                                    }
                                }
                                Text {
                                    visible: search.text.length === 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Search apps..."
                                    color: "#7b8198"
                                    font.pixelSize: 15
                                }
                            }
                        }
                    }

                    GridView {
                        id: grid
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        cellWidth: 112
                        cellHeight: 112
                        model: root.filteredApps
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Item {
                            id: cell
                            required property var modelData
                            width: grid.cellWidth
                            height: grid.cellHeight

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 6
                                radius: 18
                                color: ma.containsMouse ? "#2a2a3a" : "transparent"
                                border.color: ma.containsMouse ? "#3a4158" : "transparent"
                                border.width: 1
                                scale: ma.pressed ? 0.96 : 1.0
                                Behavior on color { ColorAnimation { duration: 120 } }
                                Behavior on scale { NumberAnimation { duration: 100 } }

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Item {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 48; height: 48
                                        Rectangle {
                                            anchors.fill: parent
                                            radius: 14
                                            color: "#2a3042"
                                            visible: appIcon.status !== Image.Ready
                                        }
                                        Text {
                                            anchors.centerIn: parent
                                            visible: appIcon.status !== Image.Ready
                                            text: "\uf135"
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 20
                                            color: "#8b7bff"
                                        }
                                        Image {
                                            id: appIcon
                                            anchors.fill: parent
                                            sourceSize: Qt.size(96, 96)
                                            fillMode: Image.PreserveAspectFit
                                            smooth: true
                                            mipmap: true
                                            asynchronous: true
                                            source: {
                                                const icon = cell.modelData.icon || cell.modelData.id || "";
                                                const candidates = [];
                                                if (icon) candidates.push(icon);
                                                if (cell.modelData.id) candidates.push(cell.modelData.id);
                                                for (let i = 0; i < candidates.length; i++) {
                                                    const c = candidates[i];
                                                    if (!c) continue;
                                                    if (c.startsWith("/")) return "file://" + c;
                                                    const p = Quickshell.iconPath(c, true);
                                                    if (p) return p;
                                                }
                                                return "";
                                            }
                                        }
                                    }
                                    Text {
                                        width: 88
                                        horizontalAlignment: Text.AlignHCenter
                                        text: cell.modelData.name || ""
                                        color: "#e6e9f5"
                                        font.pixelSize: 12
                                        elide: Text.ElideRight
                                        maximumLineCount: 2
                                        wrapMode: Text.Wrap
                                    }
                                }

                                MouseArea {
                                    id: ma
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        cell.modelData.execute();
                                        root.closeLauncher();
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        visible: root.filteredApps.length === 0
                        text: "No apps found"
                        color: "#7b8198"
                        font.pixelSize: 14
                    }
                }
            }

            Shortcut { sequence: "Escape"; onActivated: root.closeLauncher() }
        }
    }
}
