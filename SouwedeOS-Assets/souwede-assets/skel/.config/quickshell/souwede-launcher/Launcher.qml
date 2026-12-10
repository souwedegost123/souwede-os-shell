import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: root

    visible: false
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "souwede-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string query: ""
    property int currentPage: 0
    property int columns: 7
    property int rows: 4
    readonly property int pageSize: columns * rows
    readonly property var allApps: {
        var vals = DesktopEntries.applications.values || []
        var list = []
        for (var i = 0; i < vals.length; i++) {
            var e = vals[i]
            if (!e || e.noDisplay) continue
            list.push(e)
        }
        list.sort(function(a,b) {
            var an = (a.name || "").toLowerCase()
            var bn = (b.name || "").toLowerCase()
            return an < bn ? -1 : an > bn ? 1 : 0
        })
        return list
    }
    readonly property var filteredApps: {
        var q = query.trim().toLowerCase()
        if (q === "") return allApps
        var out = []
        for (var i = 0; i < allApps.length; i++) {
            var e = allApps[i]
            var name = (e.name || "").toLowerCase()
            var generic = (e.genericName || "").toLowerCase()
            var comment = (e.comment || "").toLowerCase()
            var id = (e.id || "").toLowerCase()
            if (name.indexOf(q) >= 0 || generic.indexOf(q) >= 0 || comment.indexOf(q) >= 0 || id.indexOf(q) >= 0)
                out.push(e)
        }
        return out
    }
    readonly property int pageCount: Math.max(1, Math.ceil(filteredApps.length / pageSize))
    readonly property var pageApps: {
        var start = currentPage * pageSize
        return filteredApps.slice(start, start + pageSize)
    }

    function open() {
        query = ""
        currentPage = 0
        visible = true
        searchField.forceActiveFocus()
    }
    function close() {
        visible = false
        query = ""
        currentPage = 0
    }
    function toggle() { visible ? close() : open() }
    function launchApp(entry) {
        if (!entry) return
        try { entry.execute() } catch (e) { Quickshell.execDetached(["gtk-launch", (entry.id || "") + ".desktop"]) }
        close()
    }
    function nextPage() { if (currentPage < pageCount - 1) currentPage++ }
    function prevPage() { if (currentPage > 0) currentPage-- }

    onQueryChanged: currentPage = 0
    onPageCountChanged: if (currentPage >= pageCount) currentPage = Math.max(0, pageCount - 1)

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0.05, 0.06, 0.08, 0.72)

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 40
            spacing: 24

            // Search
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(560, parent.width * 0.5)
                Layout.preferredHeight: 52
                radius: 16
                color: Qt.rgba(1,1,1,0.10)
                border.width: 1
                border.color: searchField.activeFocus ? Qt.rgba(0.49, 0.98, 1, 0.8) : Qt.rgba(1,1,1,0.14)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 10
                    Text { text: "⌕"; color: Qt.rgba(1,1,1,0.65); font.pixelSize: 22 }
                    TextInput {
                        id: searchField
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        verticalAlignment: TextInput.AlignVCenter
                        color: "white"
                        selectionColor: Qt.rgba(0.49,0.98,1,0.35)
                        selectedTextColor: "white"
                        font.pixelSize: 20
                        clip: true
                        text: root.query
                        onTextChanged: root.query = text
                        Keys.onEscapePressed: root.close()
                        Keys.onDownPressed: root.nextPage()
                        Keys.onUpPressed: root.prevPage()
                        Keys.onLeftPressed: root.prevPage()
                        Keys.onRightPressed: root.nextPage()
                        Keys.onReturnPressed: if (root.pageApps.length > 0) root.launchApp(root.pageApps[0])
                        Keys.onEnterPressed: if (root.pageApps.length > 0) root.launchApp(root.pageApps[0])
                    }
                    Text {
                        visible: root.query.length === 0 && !searchField.activeFocus
                        text: "Search apps"
                        color: Qt.rgba(1,1,1,0.35)
                        font.pixelSize: 20
                        Layout.alignment: Qt.AlignVCenter
                    }
                }
            }

            // Grid area
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        if (wheel.angleDelta.y < 0 || wheel.angleDelta.x < 0) root.nextPage()
                        else if (wheel.angleDelta.y > 0 || wheel.angleDelta.x > 0) root.prevPage()
                    }
                }

                GridView {
                    id: grid
                    anchors.centerIn: parent
                    width: Math.min(parent.width, root.columns * cellW)
                    height: Math.min(parent.height, root.rows * cellH)
                    cellWidth: cellW
                    cellHeight: cellH
                    model: root.pageApps
                    interactive: false
                    flow: GridView.FlowLeftToRight
                    snapMode: GridView.NoSnap

                    property int cellW: 150
                    property int cellH: 150

                    delegate: Item {
                        required property var modelData
                        required property int index
                        width: grid.cellWidth
                        height: grid.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 8
                            radius: 18
                            color: appMouse.containsMouse ? Qt.rgba(1,1,1,0.12) : "transparent"
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Column {
                                anchors.centerIn: parent
                                spacing: 10
                                width: parent.width - 16

                                IconImage {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    implicitSize: 72
                                    width: 72; height: 72
                                    source: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : Quickshell.iconPath("application-x-executable", true)
                                    asynchronous: true
                                    mipmap: true
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData.name || modelData.id || "App"
                                    color: "white"
                                    font.pixelSize: 14
                                    elide: Text.ElideRight
                                    maximumLineCount: 2
                                    wrapMode: Text.Wrap
                                }
                            }

                            MouseArea {
                                id: appMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.launchApp(modelData)
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: root.filteredApps.length === 0
                    text: "No apps found"
                    color: Qt.rgba(1,1,1,0.5)
                    font.pixelSize: 22
                }
            }

            // Page dots
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 10
                visible: root.pageCount > 1

                Repeater {
                    model: root.pageCount
                    delegate: Rectangle {
                        required property int index
                        width: index === root.currentPage ? 24 : 10
                        height: 10
                        radius: 5
                        color: index === root.currentPage ? "white" : Qt.rgba(1,1,1,0.35)
                        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 160 } }
                        MouseArea { anchors.fill: parent; onClicked: root.currentPage = index }
                    }
                }
            }
        }
    }

    Shortcut { sequence: "Escape"; onActivated: root.close() }
    Shortcut { sequence: "Left"; onActivated: root.prevPage() }
    Shortcut { sequence: "Right"; onActivated: root.nextPage() }
}
