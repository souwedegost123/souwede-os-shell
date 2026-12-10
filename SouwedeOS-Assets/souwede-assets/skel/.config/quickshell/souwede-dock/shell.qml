// ~/.config/quickshell/souwede-dock/shell.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    id: root

    property var pinned: []
    property bool ctxOpen: false
    property string ctxAppId: ""
    property var ctxEntry: null
    property point ctxPos: Qt.point(0, 0)
    property bool darkMode: true
    property bool dynamicColor: false
    property var schemeColors: ({})
    readonly property color _defBg: darkMode ? "#161926" : "#F2F4FA"
    readonly property color _defBgBorder: darkMode ? "#2b3145" : "#D7DCE8"
    readonly property color _defAccent: darkMode ? "#8b7bff" : "#6F87E8"
    readonly property color _defText: darkMode ? "#e6e9f5" : "#1E2433"
    readonly property color _defMuted: darkMode ? "#95a0b8" : "#6B7280"
    readonly property color _defSurface: darkMode ? "#1d2130" : "#FFFFFF"
    readonly property color _defContainer: darkMode ? "#2a3042" : "#E8ECF5"
    function sc(key, fallback) { return (dynamicColor && schemeColors[key]) ? ("#" + schemeColors[key]) : fallback; }
    function scA(key, fallback, a) { const c = String(sc(key, fallback)); return Qt.rgba(parseInt(c.slice(1,3),16)/255, parseInt(c.slice(3,5),16)/255, parseInt(c.slice(5,7),16)/255, a); }
    readonly property color bgColor: sc("surfaceContainerLow", _defBg)
    readonly property color bgBorder: sc("outlineVariant", _defBgBorder)
    readonly property color itemHover: dynamicColor ? scA("onSurface", _defText, 0.10) : (darkMode ? Qt.rgba(205/255,214/255,244/255,0.10) : Qt.rgba(0,0,0,0.06))
    readonly property color itemFocus: dynamicColor ? scA("primary", _defAccent, 0.20) : (darkMode ? Qt.rgba(203/255,166/255,247/255,0.18) : Qt.rgba(142/255,168/255,255/255,0.20))
    readonly property color itemFocusInner: dynamicColor ? scA("primary", _defAccent, 0.12) : (darkMode ? Qt.rgba(203/255,166/255,247/255,0.12) : Qt.rgba(142/255,168/255,255/255,0.12))
    readonly property color dotActive: sc("primary", _defAccent)
    readonly property color dotInactive: sc("outline", darkMode ? "#7b8198" : "#9AA5BD")
    readonly property color tooltipBg: sc("surfaceContainerHigh", darkMode ? "#181b26" : "#FFFFFF")
    readonly property color tooltipBorder: sc("outlineVariant", darkMode ? "#3a4158" : "#D7DCE8")
    readonly property color tooltipText: sc("onSurface", _defText)
    readonly property color menuBg: sc("surfaceContainer", darkMode ? "#171b27" : "#F7F9FD")
    readonly property color menuBorder: sc("outlineVariant", darkMode ? "#2f374d" : "#D7DCE8")
    readonly property color menuHover: sc("surfaceContainerHighest", darkMode ? "#2a3042" : "#E8ECF5")
    readonly property color menuText: sc("onSurface", _defText)
    readonly property color osdBg: sc("surfaceContainerHigh", darkMode ? "#181b26" : "#F7F9FD")
    readonly property color osdTrack: sc("surfaceContainerHighest", darkMode ? "#2a3042" : "#DDE3EF")
    readonly property color osdFill: sc("primary", _defAccent)
    readonly property color osdText: sc("onSurface", _defText)

    Process {
        id: themePoll
        command: ["sh","-c","echo \"$(cat ~/.config/souwede/theme-mode 2>/dev/null || echo dark)\n$(cat ~/.config/souwede/dynamic-color 2>/dev/null || echo 0)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                root.darkMode = (lines[0] || "dark").trim() !== "light";
                root.dynamicColor = (lines[1] || "0").trim() === "1";
                if (root.dynamicColor) schemePoll.running = true;
            }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: themePoll.running = true }
    Process {
        id: schemePoll
        command: ["sh","-c","cat ~/.local/state/caelestia/scheme.json 2>/dev/null || echo {}"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.schemeColors = d.colours || {};
                } catch(e) {}
            }
        }
    }

    FileView {
        id: pinFile
        path: Quickshell.statePath("souwede-dock-pins.json")
        watchChanges: false
        printErrors: false
        onLoaded: {
            try {
                const raw = text();
                if (!raw) return;
                const v = JSON.parse(raw);
                if (Array.isArray(v)) root.pinned = v;
            } catch (e) {}
        }
    }

    Component.onCompleted: {
        try { pinFile.reload(); } catch (e) {}
    }

    function notify(title, body, kind) {
        Quickshell.execDetached(["qs", "-c", "souwede-notifications", "ipc", "call", "notify", "push", title, body || "", kind || "info"]);
    }

    function savePins() { pinFile.setText(JSON.stringify(root.pinned)); }
    function norm(id) { return (id || "").toLowerCase(); }
    function sameApp(a, b) {
        a = norm(a); b = norm(b);
        if (!a || !b) return false;
        return a === b || a.indexOf(b) >= 0 || b.indexOf(a) >= 0 || a.split(".").pop() === b.split(".").pop();
    }
    function isPinned(id) { return pinned.some(p => sameApp(p, id)); }
    function pin(id) {
        if (!id || isPinned(id)) return;
        pinned = pinned.concat([id]);
        savePins();
        const e = DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id);
        root.notify("Pinned to dock", e && e.name ? e.name : id, "pin");
    }
    function unpin(id) {
        const e = DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id);
        pinned = pinned.filter(p => !sameApp(p, id));
        savePins();
        root.notify("Unpinned from dock", e && e.name ? e.name : id, "unpin");
    }

    PanelWindow {
        id: win
        anchors { bottom: true; left: true; right: true }
        implicitHeight: 110
        exclusiveZone: 66
        color: "transparent"
        mask: Region { item: hitbox }

        function toplevelsFor(id) {
            const out = [], list = ToplevelManager.toplevels.values;
            for (let i = 0; i < list.length; i++) {
                if (sameApp(list[i].appId, id)) out.push(list[i]);
            }
            return out;
        }
        function entryFor(id) {
            return DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id);
        }
        function launchApp(id) {
            const e = entryFor(id);
            if (e) { e.execute(); return; }
            if (id) Quickshell.execDetached(["gtk-launch", id]);
        }

        readonly property var runningExtra: {
            const out = [], seen = {};
            const list = ToplevelManager.toplevels.values;
            for (let i = 0; i < list.length; i++) {
                const id = list[i].appId;
                if (!id) continue;
                const key = norm(id);
                if (seen[key]) continue;
                let pinnedMatch = false;
                for (let j = 0; j < root.pinned.length; j++) if (sameApp(id, root.pinned[j])) { pinnedMatch = true; break; }
                if (!pinnedMatch) { seen[key] = true; out.push(id); }
            }
            return out;
        }
        readonly property var allIds: root.pinned.concat(runningExtra)

        Item {
            id: hitbox
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: Math.max(dock.width + 40, 1)
            height: 110

            Rectangle {
                id: dock
                visible: true
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - height - 10 + slide
                property real slide: 70
                Component.onCompleted: slide = 0
                Behavior on slide { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

                height: 62
                width: Math.max(row.implicitWidth + 28, 84)
                radius: 22
                color: root.bgColor
                border.width: 1
                border.color: root.bgBorder
                Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 1
                    height: parent.radius
                    radius: parent.radius - 1
                    color: Qt.rgba(1,1,1,0.03)
                }

                RowLayout {
                    id: row
                    anchors.centerIn: parent
                    spacing: 2

                    Repeater {
                        model: ScriptModel { values: win.allIds }

                        delegate: Item {
                            id: appItem
                            required property string modelData
                            required property int index

                            readonly property var entry: win.entryFor(modelData)
                            readonly property var wins: win.toplevelsFor(modelData)
                            readonly property bool running: wins.length > 0
                            readonly property bool focused: wins.some(w => w.activated)
                            readonly property bool pinnedItem: root.isPinned(modelData)
                            readonly property bool showGap: index === root.pinned.length && root.pinned.length > 0 && win.runningExtra.length > 0

                            property real reveal: 0
                            property real launchBounce: 0
                            Component.onCompleted: appearDelay.start()
                            Timer { id: appearDelay; interval: Math.min(index * 35, 250); onTriggered: appearAnim.start() }
                            NumberAnimation { id: appearAnim; target: appItem; property: "reveal"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
                            SequentialAnimation {
                                id: launchAnim
                                NumberAnimation { target: appItem; property: "launchBounce"; to: 1; duration: 120; easing.type: Easing.OutQuad }
                                NumberAnimation { target: appItem; property: "launchBounce"; to: 0; duration: 480; easing.type: Easing.OutBounce }
                            }

                            Layout.preferredWidth: (52 + (showGap ? 10 : 0)) * Math.max(0.01, reveal)
                            Layout.preferredHeight: 54
                            Layout.alignment: Qt.AlignVCenter
                            opacity: reveal
                            scale: 0.8 + reveal * 0.2
                            clip: false
                            Behavior on Layout.preferredWidth { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                            Behavior on opacity { NumberAnimation { duration: 200 } }

                            Rectangle {
                                visible: appItem.showGap
                                x: 2
                                anchors.verticalCenter: parent.verticalCenter
                                width: 1; height: 24
                                radius: 1
                                color: root.itemHover
                                opacity: appItem.reveal
                            }

                            Item {
                                x: appItem.showGap ? 10 : 0
                                width: 52; height: 54

                                Rectangle {
                                    id: bg
                                    anchors.centerIn: parent
                                    width: 44; height: 44
                                    radius: 14
                                    color: appItem.focused ? root.itemFocus
                                         : ma.containsMouse ? Qt.rgba(203,166,247,0.10)
                                         : "transparent"
                                    property real hoverLift: ma.containsMouse ? -4 : 0
                                    y: hoverLift - appItem.launchBounce * 16
                                    scale: ma.pressed ? 0.86 : (ma.containsMouse ? 1.14 : 1.0)
                                    rotation: ma.containsMouse ? 0 : 0
                                    Behavior on color { ColorAnimation { duration: 160 } }
                                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                                    Behavior on hoverLift { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 30; height: 30; radius: 10
                                        color: appItem.focused ? root.itemFocusInner : "transparent"
                                        Behavior on color { ColorAnimation { duration: 200 } }
                                    }
                                    Image {
                                        id: iconImg
                                        anchors.centerIn: parent
                                        width: 32; height: 32
                                        sourceSize: Qt.size(64, 64)
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        asynchronous: true
                                        property string resolved: {
                                            const id = appItem.modelData || "";
                                            const low = id.toLowerCase();
                                            const entry = appItem.entry;
                                            const explicit = {
                                                "ai.opencode.desktop": "/home/souwede/.local/share/icons/Fluent-Souwede-Blue/scalable/apps/ai.opencode.svg"
                                            };
                                            if (explicit[id]) return "file://" + explicit[id];
                                            if (explicit[low]) return "file://" + explicit[low];
                                            if (low.indexOf("firefox") >= 0) return "file:///home/souwede/.local/share/icons/Fluent-Souwede-Blue/scalable/apps/firefox.svg";

                                            const candidates = [];
                                            if (entry && entry.icon) candidates.push(entry.icon);
                                            candidates.push(id);
                                            candidates.push(low);
                                            if (low.indexOf("firefox") >= 0) candidates.push("firefox");
                                            if (low.indexOf("opencode") >= 0) candidates.push("ai.opencode");
                                            const parts = id.split(".");
                                            if (parts.length > 1) { candidates.push(parts[parts.length - 1]); candidates.push(parts[parts.length - 1].toLowerCase()); }
                                            for (let i = 0; i < candidates.length; i++) {
                                                const c = candidates[i];
                                                if (!c) continue;
                                                if (c.startsWith("/")) return "file://" + c;
                                                const p = Quickshell.iconPath(c, true);
                                                if (p && p !== "") return p;
                                            }
                                            return Quickshell.iconPath("application-x-executable");
                                        }
                                        source: resolved
                                    }
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 1
                                    width: appItem.focused ? 14 : 4
                                    height: 4; radius: 2
                                    color: appItem.focused ? root.dotActive : root.dotInactive
                                    opacity: appItem.running ? 1 : 0
                                    scale: appItem.running ? 1 : 0
                                    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                                    Behavior on opacity { NumberAnimation { duration: 150 } }
                                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                }

                                Rectangle {
                                    visible: opacity > 0.01
                                    opacity: ma.containsMouse && !root.ctxOpen ? 1 : 0
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: bg.top
                                    anchors.bottomMargin: 10
                                    z: 20
                                    width: tip.implicitWidth + 16
                                    height: 28
                                    radius: 9
                                    color: root.tooltipBg
                                    border.color: root.tooltipBorder
                                    border.width: 1
                                    scale: ma.containsMouse && !root.ctxOpen ? 1 : 0.96
                                    Behavior on opacity { NumberAnimation { duration: 120 } }
                                    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                                    Text {
                                        id: tip
                                        anchors.centerIn: parent
                                        text: appItem.entry && appItem.entry.name ? appItem.entry.name : appItem.modelData
                                        color: root.tooltipText
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                    }
                                }

                                MouseArea {
                                    id: ma
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => {
                                        if (mouse.button === Qt.RightButton) {
                                            const p = appItem.mapToItem(ctxWin.contentItem, appItem.width / 2, 0);
                                            root.ctxPos = Qt.point(p.x, p.y);
                                            root.ctxAppId = appItem.modelData;
                                            root.ctxEntry = appItem.entry;
                                            root.ctxOpen = true;
                                            return;
                                        }
                                        root.ctxOpen = false;
                                        if (mouse.button === Qt.MiddleButton) { launchAnim.restart(); win.launchApp(appItem.modelData); return; }
                                        if (appItem.running) {
                                            const active = appItem.wins.find(w => w.activated);
                                            if (active) active.minimize = !active.minimize;
                                            else appItem.wins[0].activate();
                                        } else {
                                            launchAnim.restart();
                                            win.launchApp(appItem.modelData);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        id: ctxWin
        screen: win.screen
        anchors { top: true; bottom: true; left: true; right: true }
        visible: root.ctxOpen || menu.opacity > 0.01
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "souwede-dock-menu"

        MouseArea { anchors.fill: parent; onClicked: root.ctxOpen = false }

        Rectangle {
            id: menu
            property real openT: root.ctxOpen ? 1 : 0
            Behavior on openT { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            x: Math.max(8, Math.min(parent.width - width - 8, root.ctxPos.x - width / 2))
            y: Math.max(8, parent.height - 90 - height - (1 - openT) * 8)
            width: 200
            height: menuCol.implicitHeight + 12
            radius: 14
            color: root.menuBg
            border.color: root.menuBorder
            border.width: 1
            opacity: openT
            scale: 0.98 + openT * 0.02
            transformOrigin: Item.Bottom

            ColumnLayout {
                id: menuCol
                anchors { fill: parent; margins: 7 }
                spacing: 4

                Repeater {
                    model: {
                        const items = [{ label: "New Window", action: "new" }];
                        items.push({ label: root.isPinned(root.ctxAppId) ? "Unpin from Dock" : "Pin to Dock", action: "pin" });
                        const wins = win.toplevelsFor(root.ctxAppId);
                        if (wins.length > 0) items.push({ label: "Quit", action: "quit" });
                        return items;
                    }
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: 11
                        color: mi.containsMouse ? (modelData.action === "quit" ? (root.darkMode ? "#5a2a35" : "#FFDCE3") : root.menuHover) : "transparent"
                        scale: mi.pressed ? 0.98 : 1.0
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on scale { NumberAnimation { duration: 80 } }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left; anchors.leftMargin: 12
                            text: modelData.label
                            color: modelData.action === "quit" ? (root.darkMode ? "#ff7a90" : "#C6284D") : root.menuText
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }
                        MouseArea {
                            id: mi
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const act = modelData.action;
                                const id = root.ctxAppId;
                                root.ctxOpen = false;
                                if (act === "new") win.launchApp(id);
                                else if (act === "pin") { if (root.isPinned(id)) root.unpin(id); else root.pin(id); }
                                else if (act === "quit") { const ws = win.toplevelsFor(id); for (let i=0;i<ws.length;i++) ws[i].close(); }
                            }
                        }
                    }
                }
            }
        }
    }
}
