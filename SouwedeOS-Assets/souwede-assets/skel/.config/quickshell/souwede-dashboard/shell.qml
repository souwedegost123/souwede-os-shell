import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: root
    property bool hoverTop: false
    property bool hoverPanel: false
    property bool revealed: hoverTop || hoverPanel
    property string cpu: "--%"
    property string mem: "--%"
    property string uptime: "--"
    property string net: "Offline"
    property real volume: 0.5
    property bool muted: false
    property real brightness: 0.5
    property int calMonth: new Date().getMonth()
    property int calYear: new Date().getFullYear()

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    Timer { id: hideTimer; interval: 320; onTriggered: { if (!root.hoverTop && !root.hoverPanel) { root.hoverTop = false; root.hoverPanel = false; } } }

    function daysInMonth(m, y) { return new Date(y, m + 1, 0).getDate(); }
    function firstDay(m, y) { return new Date(y, m, 1).getDay(); }
    function monthName(m) { return ["January","February","March","April","May","June","July","August","September","October","November","December"][m]; }
    function calendarCells() {
        const cells = [];
        const dim = daysInMonth(calMonth, calYear);
        const first = firstDay(calMonth, calYear);
        const prevDim = daysInMonth((calMonth + 11) % 12, calMonth === 0 ? calYear - 1 : calYear);
        for (let i = 0; i < 42; i++) {
            const dayNum = i - first + 1;
            if (dayNum < 1) cells.push({ day: prevDim + dayNum, current: false, today: false });
            else if (dayNum > dim) cells.push({ day: dayNum - dim, current: false, today: false });
            else {
                const now = new Date();
                const isToday = dayNum === now.getDate() && calMonth === now.getMonth() && calYear === now.getFullYear();
                cells.push({ day: dayNum, current: true, today: isToday });
            }
        }
        return cells;
    }

    Process {
        id: statsProc
        command: ["sh", "-c", "awk '/^cpu /{u=$2+$4; t=$2+$4+$5; print u,t}' /proc/stat; free -m | awk '/Mem:/{printf \"%.0f\", $3/$2*100}'; echo; uptime -p | sed 's/up //; s/ hours\\?/h/; s/ minutes\\?/m/; s/,//g'"]
        stdout: StdioCollector {
            property var prev: null
            onStreamFinished: {
                const lines = (text || "").trim().split("\n");
                if (lines.length > 0) {
                    const p = lines[0].trim().split(/\s+/).map(Number);
                    if (p.length >= 2) {
                        if (prev) { const du=p[0]-prev[0], dt=p[1]-prev[1]; if (dt>0) root.cpu = Math.round(du/dt*100)+"%"; }
                        prev = p;
                    }
                }
                if (lines.length > 1 && lines[1].trim()) root.mem = lines[1].trim() + "%";
                if (lines.length > 2 && lines[2].trim()) root.uptime = lines[2].trim();
            }
        }
    }
    Process {
        id: netProc
        command: ["sh", "-c", "nmcli -t -f NAME,TYPE connection show --active | awk -F: '$2==\"802-11-wireless\"{print $1; exit}'"]
        stdout: StdioCollector { onStreamFinished: { const s=(text||"").trim(); root.net = s || "Offline"; } }
    }
    Process {
        id: brightProc
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = (text || "").trim().split(",");
                if (parts.length > 3) { const v = parseInt(parts[3]) / 100; if (!isNaN(v)) root.brightness = Math.max(0, Math.min(1, v)); }
            }
        }
    }
    Process { id: brightSet }
    Timer { interval: 4000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { statsProc.running = true; netProc.running = true; brightProc.running = true; } }

    Connections {
        target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
        function onVolumeChanged() { const a = Pipewire.defaultAudioSink?.audio; if (a) root.volume = a.volume; }
        function onMutedChanged() { const a = Pipewire.defaultAudioSink?.audio; if (a) root.muted = a.muted; }
    }

    PanelWindow {
        id: win
        anchors { top: true; left: true; right: true }
        implicitHeight: 430
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "souwede-dashboard"
        WlrLayershell.layer: WlrLayer.Overlay
        mask: Region { item: topStrip; Region { item: panel } }

        Item {
            id: topStrip
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
            width: Math.min(parent.width - 200, 560)
            height: 8
            HoverHandler {
                onHoveredChanged: {
                    root.hoverTop = hovered;
                    if (hovered) hideTimer.stop();
                    else hideTimer.restart();
                }
            }
        }

        Rectangle {
            id: handle
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.revealed ? 10 : 4
            width: root.revealed ? 140 : (root.hoverTop ? 84 : 48)
            height: root.revealed ? 5 : 4
            radius: height / 2
            color: root.revealed ? Qt.rgba(0.545,0.482,1,0.9) : Qt.rgba(0.545,0.482,1, root.hoverTop ? 0.6 : 0.25)
            Behavior on width { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
            Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        Rectangle {
            id: panel
            property real t: root.revealed ? 1 : 0
            readonly property real targetW: Math.min(win.width - 80, 1120)
            readonly property real targetH: 340
            Behavior on t { NumberAnimation { duration: 520; easing.type: Easing.OutCubic } }

            anchors.horizontalCenter: parent.horizontalCenter
            y: 20 - (1 - t) * 44
            width: 180 + (targetW - 180) * t
            height: 56 + (targetH - 56) * t
            radius: 30 - 8 * t
            opacity: Math.min(1, t * 1.5)
            visible: t > 0.005
            clip: true
            color: "#f0141822"
            border.width: 1
            border.color: Qt.rgba(0.545,0.482,1, 0.15 + 0.2 * t)

            Rectangle {
                anchors.fill: parent; radius: parent.radius; color: "transparent"
                border.width: 1; border.color: Qt.rgba(0.36,0.784,1, 0.06 * panel.t)
            }
            Rectangle { // top sheen
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                height: 60; radius: parent.radius
                gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1,1,1,0.04 * panel.t) } GradientStop { position: 1; color: "transparent" } }
            }

            HoverHandler {
                onHoveredChanged: {
                    root.hoverPanel = hovered;
                    if (hovered) hideTimer.stop();
                    else hideTimer.restart();
                }
            }

            Item {
                id: content
                width: panel.targetW
                height: panel.targetH
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                opacity: Math.max(0, (panel.t - 0.15) / 0.85)
                scale: 0.97 + 0.03 * Math.max(0, (panel.t - 0.15) / 0.85)

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 16

                    // Left column: clock + calendar
                    ColumnLayout {
                        Layout.preferredWidth: 320
                        Layout.fillHeight: true
                        spacing: 14

                        Rectangle {
                            id: clockCard
                            Layout.fillWidth: true; Layout.preferredHeight: 132
                            radius: 20; color: "#1a2030"; border.width: 1; border.color: "#303a52"
                            property real a: Math.max(0, (panel.t - 0.2) / 0.8)
                            opacity: a; transform: Translate { y: (1-clockCard.a)*16 }

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 18; spacing: 2
                                Text { text: Qt.formatDate(new Date(), "dddd, MMMM d"); color: "#7b8198"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.letterSpacing: 0.5 }
                                Text { id: clockBig; text: Qt.formatTime(new Date(), "hh:mm"); color: "#eaf0ff"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 46; font.bold: true }
                                RowLayout { spacing: 8
                                    Rectangle { width: 8; height: 8; radius: 4; color: "#7ee787" }
                                    Text { text: root.net; color: "#95a0b8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; elide: Text.ElideRight }
                                }
                            }
                            Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: clockBig.text = Qt.formatTime(new Date(), "hh:mm") }
                        }

                        Rectangle {
                            id: calCard
                            Layout.fillWidth: true; Layout.fillHeight: true
                            radius: 20; color: "#171c2a"; border.width: 1; border.color: "#2d354a"
                            property real a: Math.max(0, (panel.t - 0.28) / 0.72)
                            opacity: a; transform: Translate { y: (1-calCard.a)*20 }

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 16; spacing: 8
                                Text { text: root.monthName(root.calMonth) + " " + root.calYear; color: "#e6e9f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true }
                                GridLayout {
                                    columns: 7; columnSpacing: 2; rowSpacing: 2; Layout.fillWidth: true
                                    Repeater {
                                        model: ["S","M","T","W","T","F","S"]
                                        delegate: Text { required property string modelData; text: modelData; color: "#6b728a"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; horizontalAlignment: Text.AlignHCenter; Layout.preferredWidth: 34 }
                                    }
                                    Repeater {
                                        model: ScriptModel { values: root.calendarCells() }
                                        delegate: Rectangle {
                                            required property var modelData
                                            Layout.preferredWidth: 34; Layout.preferredHeight: 24; radius: 7
                                            color: modelData.today ? "#8b7bff" : "transparent"
                                            Text { anchors.centerIn: parent; text: modelData.day; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                                                color: modelData.today ? "#12121c" : (modelData.current ? "#c8d0e0" : "#4b5268"); font.bold: modelData.today }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Middle: stats + sliders
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.fillHeight: true; spacing: 14

                        Rectangle {
                            id: statsCard
                            Layout.fillWidth: true; Layout.fillHeight: true
                            radius: 20; color: "#171c2a"; border.width: 1; border.color: "#2d354a"
                            property real a: Math.max(0, (panel.t - 0.32) / 0.68)
                            opacity: a; transform: Translate { y: (1-statsCard.a)*18 }

                            GridLayout {
                                anchors.fill: parent; anchors.margins: 18; columns: 2; columnSpacing: 12; rowSpacing: 12
                                Repeater {
                                    model: [
                                        { label: "CPU", value: root.cpu, icon: "\uf2db", color: "#8b7bff" },
                                        { label: "MEMORY", value: root.mem, icon: "\uf538", color: "#5cc8ff" },
                                        { label: "UPTIME", value: root.uptime, icon: "\uf017", color: "#7ee787" },
                                        { label: "NETWORK", value: root.net, icon: "\uf1eb", color: "#f9e2af" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 16
                                        color: sm.containsMouse ? "#232a3d" : "#1d2434"; border.width: 1; border.color: sm.containsMouse ? "#3e4a66" : "#303a52"
                                        Behavior on color { ColorAnimation { duration: 120 } }
                                        RowLayout {
                                            anchors.fill: parent; anchors.margins: 14; spacing: 12
                                            Rectangle { Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 11; color: Qt.rgba(1,1,1,0.04)
                                                Text { anchors.centerIn: parent; text: modelData.icon; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; color: modelData.color } }
                                            ColumnLayout { Layout.fillWidth: true; spacing: 2
                                                Text { text: modelData.label; color: "#6f7890"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 1 }
                                                Text { text: modelData.value; color: "#e6e9f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true } }
                                        }
                                        MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            id: slidersCard
                            Layout.fillWidth: true; Layout.preferredHeight: 118
                            radius: 20; color: "#1a2030"; border.width: 1; border.color: "#303a52"
                            property real a: Math.max(0, (panel.t - 0.4) / 0.6)
                            opacity: a; transform: Translate { y: (1-slidersCard.a)*20 }

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 18; spacing: 14

                                // Sound and brightness moved to Caelestia shell OSD
                            }
                        }
                    }

                    // Right: actions
                    Rectangle {
                        id: actionsCard
                        Layout.preferredWidth: 240; Layout.fillHeight: true
                        radius: 20; color: "#1a2030"; border.width: 1; border.color: "#303a52"
                        property real a: Math.max(0, (panel.t - 0.36) / 0.64)
                        opacity: a; transform: Translate { x: (1-actionsCard.a)*20 }

                        ColumnLayout {
                            anchors.fill: parent; anchors.margins: 16; spacing: 10
                            Text { text: "QUICK ACTIONS"; color: "#6f7890"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.letterSpacing: 1.5 }
                            Repeater {
                                model: [
                                    { label: "Screenshot", sub: "Save & copy", icon: "\uf030", color: "#5cc8ff", cmd: ["sh","-c","mkdir -p ~/Pictures && f=~/Pictures/screenshot-$(date +%s).png && (gnome-screenshot -f \"$f\" -c || grim \"$f\") && qs -c souwede-notifications ipc call notify push \"Screenshot saved\" \"$f\" screenshot"] },
                                    { label: "Record", sub: "Open Kooha", icon: "\uf03d", color: "#ff7a90", cmd: ["sh","-c","command -v kooha >/dev/null && kooha || qs -c souwede-notifications ipc call notify push \"Recorder missing\" \"Install kooha\" info"] },
                                    { label: "Launcher", sub: "Open apps", icon: "\uf002", color: "#8b7bff", cmd: ["qs","-c","souwede-launcher","ipc","call","launcher","toggle"] },
                                    { label: "Settings", sub: "System", icon: "\uf013", color: "#7ee787", cmd: ["gnome-control-center"] }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true; Layout.preferredHeight: 52; radius: 14
                                    color: am.containsMouse ? "#252d42" : "#1f2636"; border.width: 1; border.color: am.containsMouse ? "#3e4a66" : "#303a52"
                                    scale: am.pressed ? 0.985 : 1.0
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Behavior on scale { NumberAnimation { duration: 80 } }
                                    RowLayout {
                                        anchors.fill: parent; anchors.margins: 12; spacing: 12
                                        Rectangle { Layout.preferredWidth: 30; Layout.preferredHeight: 30; radius: 9; color: Qt.rgba(1,1,1,0.04)
                                            Text { anchors.centerIn: parent; text: modelData.icon; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; color: modelData.color } }
                                        ColumnLayout { Layout.fillWidth: true; spacing: 0
                                            Text { text: modelData.label; color: "#e6e9f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: true }
                                            Text { text: modelData.sub; color: "#6f7890"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 } }
                                    }
                                    MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: { root.hoverTop = false; root.hoverPanel = false; Quickshell.execDetached(modelData.cmd); } }
                                }
                            }
                            Item { Layout.fillHeight: true }
                        }
                    }
                }
            }
        }
    }
}
