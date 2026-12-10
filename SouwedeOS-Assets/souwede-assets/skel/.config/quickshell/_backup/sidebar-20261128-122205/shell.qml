//@ pragma UseQApplication
// Material You Rail — slim docked sidebar (LEFT edge) with Material You widgets
//
//  • 64px bar that reserves screen space; hover to expand to a 232px widget board
//  • widgets: stacked clock, cookie clock, weather, concentric system rings,
//    toggles + volume, battery, now-playing (MPRIS), power menu
//  • pick a colour scheme below:  blue | peach | sage | lilac
//
// Run:   qs -c sidebar        (file at ~/.config/quickshell/sidebar/shell.qml)
// Needs: quickshell, curl (weather), nmcli, bluetoothctl, wpctl (all optional),
//        font "Material Symbols Rounded" (ttf-material-symbols-variable)

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: root

    // ───────── settings ─────────
    property string scheme: "blue"      // blue | peach | sage | lilac
    property bool   darkMode: true
    property real   transparency: 0.0
    property bool   fahrenheit: true
    property string weatherLoc: ""      // "" = auto by IP, or e.g. "Bismarck"
    readonly property int slimW: 56
    readonly property int wideW: 220

    readonly property var palettes: ({
        blue:  { a: "#CFE0FF", b: "#D9E2F2", c: "#E8D8F7", acc: "#79A6FF", ink: "#10203D", rail: "#10131B", surf: "#1D2029", text: "#E3E6F0", dim: "#A9AFC0", lrail:"#EEF2FB", lsurf:"#F7F9FF", ltext:"#182033", ldim:"#5D677C" },
        peach: { a: "#FFD6C9", b: "#F7E1D0", c: "#CFE3D6", acc: "#F4906F", ink: "#3A1C12", rail: "#1B1311", surf: "#2A1F1C", text: "#F3E4DE", dim: "#BBA69F", lrail:"#FFF3EE", lsurf:"#FFF9F7", ltext:"#2E1A14", ldim:"#7A625A" },
        sage:  { a: "#CBE8DC", b: "#DCE6D5", c: "#F3E3C6", acc: "#63B995", ink: "#10291F", rail: "#0F1714", surf: "#1B2622", text: "#DFEBE5", dim: "#9DB1A8", lrail:"#EFF7F3", lsurf:"#F8FCFA", ltext:"#16261F", ldim:"#60746B" },
        lilac: { a: "#E3D4F7", b: "#F0D9E8", c: "#CFE0F8", acc: "#AC85F2", ink: "#25173F", rail: "#131019", surf: "#211B2B", text: "#ECE4F5", dim: "#B0A5C2", lrail:"#F5F1FB", lsurf:"#FCFAFF", ltext:"#231A33", ldim:"#716582" }
    })
    readonly property var _basePal: palettes[scheme] || palettes.blue
    readonly property var pal: ({
        a: _basePal.a, b: _basePal.b, c: _basePal.c, acc: _basePal.acc, ink: _basePal.ink,
        rail: darkMode ? fade(_basePal.rail, 1 - transparency) : fade(_basePal.lrail, 1 - transparency * 0.35),
        surf: darkMode ? _basePal.surf : _basePal.lsurf,
        text: darkMode ? _basePal.text : _basePal.ltext,
        dim:  darkMode ? _basePal.dim  : _basePal.ldim
    })
    function fade(c, a) { const k = Qt.color(c); return Qt.rgba(k.r, k.g, k.b, a); }

    // ───────── live state ─────────
    property bool sidebarExpanded: false
    property int  cpu: 0
    property int  ram: 0
    property int  disk: 0
    property int  battery: -1           // -1 = no battery
    property bool charging: false
    property bool wifiOn: true
    property bool btOn: false
    property bool dnd: false            // local toggle (hook to mako/swaync if you like)
    property bool wifiMenuOpen: false
    property bool btMenuOpen: false
    property var  wifiNetworks: []
    property var  btDevices: []
    property bool wifiScanning: false
    property bool btScanning: false
    property real volume: 0.5
    property bool muted: false
    property bool dragging: false
    property int  temp: 72
    property string wxKind: "partly"
    property string wxDesc: ""
    property var  _cpuPrev: null

    readonly property var player: {
        const ps = Mpris.players.values;
        for (const p of ps) if (p.isPlaying) return p;
        return ps.length > 0 ? ps[0] : null;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
        property int hours: date.getHours()
        property int minutes: date.getMinutes()
        property int seconds: date.getSeconds()
    }


    Process {
        id: souwedeSettings
        command: ["sh","-c","echo \"$(cat ~/.config/souwede/theme-mode 2>/dev/null || echo dark)\\n$(cat ~/.config/souwede/transparency 2>/dev/null || echo 0)\\n$(cat ~/.config/souwede/color-scheme 2>/dev/null || echo blue)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const mode = (lines[0] || "dark").trim();
                const tr = parseFloat((lines[1] || "0").trim());
                const sch = (lines[2] || "blue").trim();
                root.darkMode = mode !== "light";
                root.transparency = isNaN(tr) ? 0 : Math.max(0, Math.min(0.5, tr));
                if (root.palettes[sch]) root.scheme = sch;
            }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: souwedeSettings.running = true }
    Process {
        id: poll
        command: ["sh", "-c",
            "echo cpu=$(head -1 /proc/stat);" +
            "echo mem=$(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{printf \"%d\",(t-a)*100/t}' /proc/meminfo);" +
            "echo disk=$(df / --output=pcent | tail -1 | tr -dc 0-9);" +
            "echo bat=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1);" +
            "echo chg=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1);" +
            "echo wifi=$(nmcli radio wifi 2>/dev/null);" +
            "echo bt=$(bluetoothctl show 2>/dev/null | grep -c 'Powered: yes');" +
            "echo vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const l of text.split("\n")) {
                    const i = l.indexOf("=");
                    if (i < 0) continue;
                    const k = l.slice(0, i), v = l.slice(i + 1).trim();
                    if (k === "cpu") {
                        const n = v.split(/\s+/).slice(1).map(Number);
                        const idle = n[3] + n[4];
                        let total = 0;
                        for (let j = 0; j < 8; j++) total += n[j];
                        if (root._cpuPrev) {
                            const dt = total - root._cpuPrev.t, di = idle - root._cpuPrev.i;
                            if (dt > 0) root.cpu = Math.round(100 * (dt - di) / dt);
                        }
                        root._cpuPrev = { t: total, i: idle };
                    }
                    else if (k === "mem")  root.ram = parseInt(v) || 0;
                    else if (k === "disk") root.disk = parseInt(v) || 0;
                    else if (k === "bat")  root.battery = v === "" ? -1 : parseInt(v);
                    else if (k === "chg")  root.charging = (v === "Charging" || v === "Full");
                    else if (k === "wifi") root.wifiOn = (v === "enabled");
                    else if (k === "bt")   root.btOn = (v === "1");
                    else if (k === "vol" && !root.dragging) {
                        const m = v.match(/([0-9.]+)/);
                        if (m) root.volume = Math.min(1, parseFloat(m[1]));
                        root.muted = v.indexOf("MUTED") >= 0;
                    }
                }
            }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: poll.running = true }

    function kindOf(code) {
        code = parseInt(code);
        if (code === 113) return "clear";
        if (code === 116) return "partly";
        if ([119, 122, 143, 248, 260].indexOf(code) >= 0) return "cloud";
        if ([179, 182, 185, 227, 230, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377, 392, 395].indexOf(code) >= 0) return "snow";
        if (code === 200 || code === 386 || code === 389) return "storm";
        return "rain";
    }
    Process {
        id: wx
        command: ["sh", "-c", "curl -s -m 8 'https://wttr.in/" + root.weatherLoc + "?format=j1'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const c = JSON.parse(text).current_condition[0];
                    root.temp = parseInt(root.fahrenheit ? c.temp_F : c.temp_C);
                    root.wxKind = root.kindOf(c.weatherCode);
                    root.wxDesc = c.weatherDesc[0].value;
                } catch (e) { /* offline: keep last values */ }
            }
        }
    }
    Timer { interval: 1200000; running: true; repeat: true; triggeredOnStart: true; onTriggered: wx.running = true }

    function sh(cmd) { Quickshell.execDetached(cmd); }

    Timer {
        id: volTimer; interval: 70
        onTriggered: root.sh(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", root.volume.toFixed(2)])
    }

    Process {
        id: wifiScan
        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan yes 2>/dev/null | head -12"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {};
                const out = [];
                for (const line of text.split("\n")) {
                    if (!line.trim()) continue;
                    const parts = line.split(":");
                    const inUse = parts[0] === "*";
                    const security = parts.length > 3 ? parts[parts.length - 1] : "";
                    const signal = parts.length > 3 ? parts[parts.length - 2] : "0";
                    const ssid = parts.slice(1, parts.length - 2).join(":").replace(/\\:/g, ":").trim();
                    if (!ssid || seen[ssid]) continue;
                    seen[ssid] = true;
                    out.push({ ssid: ssid, signal: parseInt(signal) || 0, security: security || "--", inUse: inUse });
                }
                out.sort((a,b) => (b.inUse?1:0)-(a.inUse?1:0) || b.signal-a.signal);
                root.wifiNetworks = out;
                root.wifiScanning = false;
            }
        }
        onExited: root.wifiScanning = false
    }

    Process {
        id: btScan
        command: ["sh", "-c", "bluetoothctl devices 2>/dev/null | head -12; echo '---'; bluetoothctl devices Connected 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const sections = text.split("\n---\n");
                const connected = {};
                for (const l of (sections[1] || "").split("\n")) {
                    const m = l.match(/^Device\s+(\S+)/);
                    if (m) connected[m[1]] = true;
                }
                const out = [];
                for (const l of (sections[0] || "").split("\n")) {
                    const m = l.match(/^Device\s+(\S+)\s+(.*)$/);
                    if (!m) continue;
                    out.push({ mac: m[1], name: m[2] || m[1], connected: !!connected[m[1]] });
                }
                out.sort((a,b) => (b.connected?1:0)-(a.connected?1:0));
                root.btDevices = out;
                root.btScanning = false;
            }
        }
        onExited: root.btScanning = false
    }

    function refreshWifi() { root.wifiScanning = true; wifiScan.running = true; }
    function refreshBt() { root.btScanning = true; btScan.running = true; }
    function closeMenus() { root.wifiMenuOpen = false; root.btMenuOpen = false; }
    function setVol(v) {
        root.volume = Math.max(0, Math.min(1, v));
        root.muted = false;
        if (!volTimer.running) volTimer.start();
    }

    // ───────── building blocks (no outside ids inside inline components) ─────────
    component Ic: Text {
        font.family: "Material Symbols Rounded"
        font.pixelSize: 20
        color: "white"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // rounded Material tile with soft entrance + hover pop
    component Tile: Rectangle {
        id: t
        property int idx: 0
        property bool shown: false
        radius: 26
        opacity: shown ? 1 : 0
        scale: hov.hovered ? 1.025 : 1
        Behavior on scale   { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: 320 + t.idx * 70 } }
        transform: Translate {
            x: t.shown ? 0 : -24
            Behavior on x { NumberAnimation { duration: 450 + t.idx * 70; easing.type: Easing.OutCubic } }
        }
        HoverHandler { id: hov }
    }

    // toggle that morphs circle <-> squircle
    component Dial: Rectangle {
        id: b
        property string icon
        property bool on: false
        property color accent: "#79A6FF"
        property color ink: "#10203D"
        property color offBg: Qt.rgba(1, 1, 1, 0.09)
        property color offInk: "#E3E6F0"
        signal clicked()
        signal scrolled(int dir)
        implicitWidth: 40; implicitHeight: 40
        radius: on ? width / 2 : width * 0.34
        color: on ? accent : offBg
        Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        Behavior on color  { ColorAnimation { duration: 200 } }
        Behavior on width  { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        scale: press.pressed ? 0.88 : 1
        Behavior on scale { NumberAnimation { duration: 110 } }
        Ic { anchors.centerIn: parent; text: b.icon; font.pixelSize: parent.width * 0.5; color: b.on ? b.ink : b.offInk }
        MouseArea {
            id: press
            anchors.fill: parent
            onClicked: b.clicked()
            onWheel: w => b.scrolled(w.angleDelta.y > 0 ? 1 : -1)
        }
    }

    // three concentric progress rings (CPU / RAM / disk)
    component Concentric: Item {
        id: cc
        property real v1: 0
        property real v2: 0
        property real v3: 0
        property real s1: 0
        property real s2: 0
        property real s3: 0
        property color c1: "#CFE0FF"
        property color c2: "#D9E2F2"
        property color c3: "#E8D8F7"
        Behavior on s1 { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        Behavior on s2 { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        Behavior on s3 { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        onV1Changed: s1 = v1
        onV2Changed: s2 = v2
        onV3Changed: s3 = v3
        onS1Changed: cv.requestPaint()
        onS2Changed: cv.requestPaint()
        onS3Changed: cv.requestPaint()
        onC1Changed: cv.requestPaint()
        Canvas {
            id: cv
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const lw = Math.max(3, width / 11), gap = lw * 0.55;
                const cx = width / 2, cy = height / 2;
                const vals = [cc.s1, cc.s2, cc.s3], cols = [cc.c1, cc.c2, cc.c3];
                ctx.lineWidth = lw;
                ctx.lineCap = "round";
                for (let i = 0; i < 3; i++) {
                    const r = width / 2 - lw / 2 - 1 - i * (lw + gap);
                    ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.08);
                    ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.stroke();
                    if (vals[i] > 0.5) {
                        ctx.strokeStyle = cols[i];
                        ctx.beginPath();
                        ctx.arc(cx, cy, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * vals[i] / 100);
                        ctx.stroke();
                    }
                }
            }
        }
    }

    // scalloped "cookie" analog clock
    component CookieClock: Item {
        id: ck
        property int hours: 0
        property int minutes: 0
        property int seconds: 0
        property color cookie: "#D9E2F2"
        property color ink: "#10203D"
        property color accent: "#79A6FF"
        onCookieChanged: cv.requestPaint()
        Canvas {
            id: cv
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const cx = width / 2, cy = height / 2, R = width / 2;
                ctx.beginPath();
                for (let i = 0; i <= 360; i++) {
                    const a = i * Math.PI / 180;
                    const r = R * (0.93 + 0.07 * Math.cos(10 * a));
                    const x = cx + r * Math.cos(a), y = cy + r * Math.sin(a);
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
                ctx.closePath();
                ctx.fillStyle = ck.cookie;
                ctx.fill();
            }
        }
        Repeater {
            model: 4
            Rectangle {
                required property int index
                width: 3; height: 3; radius: 2
                color: Qt.rgba(ck.ink.r, ck.ink.g, ck.ink.b, 0.4)
                x: ck.width / 2 - 1.5 + ck.width * 0.37 * Math.sin(index * Math.PI / 2)
                y: ck.height / 2 - 1.5 - ck.height * 0.37 * Math.cos(index * Math.PI / 2)
            }
        }
        Rectangle {
            width: 5; height: ck.height * 0.23; radius: 3; color: ck.ink
            x: ck.width / 2 - width / 2; y: ck.height / 2 - height
            transformOrigin: Item.Bottom
            rotation: ((ck.hours % 12) + ck.minutes / 60) * 30
            Behavior on rotation { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        }
        Rectangle {
            width: 4; height: ck.height * 0.34; radius: 2; color: ck.ink
            x: ck.width / 2 - width / 2; y: ck.height / 2 - height
            transformOrigin: Item.Bottom
            rotation: ck.minutes * 6 + ck.seconds * 0.1
            Behavior on rotation { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        }
        Rectangle {
            width: 2; height: ck.height * 0.38; radius: 1; color: ck.accent
            x: ck.width / 2 - width / 2; y: ck.height / 2 - height
            transformOrigin: Item.Bottom
            rotation: ck.seconds * 6
            Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }
        Rectangle { width: 9; height: 9; radius: 5; color: ck.accent; anchors.centerIn: parent }
    }

    component WeatherIcon: Item {
        id: w
        property string kind: "partly"
        implicitWidth: 66; implicitHeight: 52
        readonly property bool hasSun: kind === "clear" || kind === "partly"
        readonly property bool hasCloud: kind !== "clear"
        readonly property color cloudCol: (kind === "rain" || kind === "storm" || kind === "cloud") ? "#B7C4E4" : "#FFFFFF"
        Rectangle {
            visible: w.hasSun
            width: w.kind === "clear" ? 46 : 34; height: width; radius: width / 2
            x: w.kind === "clear" ? 10 : 0; y: w.kind === "clear" ? 3 : 0
            gradient: Gradient {
                GradientStop { position: 0; color: "#FFD84A" }
                GradientStop { position: 1; color: "#FF9F1C" }
            }
        }
        Item {
            visible: w.hasCloud
            x: 12; y: 12; width: 54; height: 34
            Rectangle { x: 0;  y: 12; width: 54; height: 22; radius: 11; color: w.cloudCol }
            Rectangle { x: 8;  y: 4;  width: 22; height: 22; radius: 11; color: w.cloudCol }
            Rectangle { x: 20; y: 0;  width: 28; height: 28; radius: 14; color: w.cloudCol }
        }
        Repeater {
            model: (w.kind === "rain" || w.kind === "storm") ? 3 : 0
            Rectangle {
                required property int index
                width: 3; height: 9; radius: 2; color: "#4C9BFF"
                x: 22 + index * 11; y: 42 + (index % 2) * 3; rotation: 15
            }
        }
        Repeater {
            model: w.kind === "snow" ? 3 : 0
            Rectangle {
                required property int index
                width: 5; height: 5; radius: 3; color: "white"
                x: 22 + index * 11; y: 43 + (index % 2) * 4
            }
        }
    }

    // ───────── the bar, one per screen ─────────
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusiveZone: root.slimW
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "souwede-sidebar"
            mask: Region { item: rail; Region { item: wifiMenu } Region { item: btMenu } Region { item: catchAll } }

            Item {
                id: catchAll
                x: 0; y: 0
                width: (root.sidebarExpanded || root.wifiMenuOpen || root.btMenuOpen) ? win.width : 0
                height: (root.sidebarExpanded || root.wifiMenuOpen || root.btMenuOpen) ? win.height : 0
                visible: width > 0
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onPositionChanged: mouse => {
                    if (!(root.sidebarExpanded || root.wifiMenuOpen || root.btMenuOpen)) return;
                    const inRail = mouse.x >= rail.x && mouse.x <= rail.x + rail.width && mouse.y >= rail.y && mouse.y <= rail.y + rail.height;
                    const inWifi = wifiMenu.visible && mouse.x >= wifiMenu.x && mouse.x <= wifiMenu.x + wifiMenu.width && mouse.y >= wifiMenu.y && mouse.y <= wifiMenu.y + wifiMenu.height;
                    const inBt = btMenu.visible && mouse.x >= btMenu.x && mouse.x <= btMenu.x + btMenu.width && mouse.y >= btMenu.y && mouse.y <= btMenu.y + btMenu.height;
                    const inside = inRail || inWifi || inBt;
                    if (inside) { collapseT.stop(); }
                    else { win.railHover = false; win.menuHover = false; expandT.stop(); collapseT.restart(); }
                }
                onExited: {
                    if (root.sidebarExpanded || root.wifiMenuOpen || root.btMenuOpen) {
                        win.railHover = false; win.menuHover = false; expandT.stop(); collapseT.restart();
                    }
                }
                onClicked: mouse => {
                    if (!(root.sidebarExpanded || root.wifiMenuOpen || root.btMenuOpen)) return;
                    const inRail = mouse.x >= rail.x && mouse.x <= rail.x + rail.width && mouse.y >= rail.y && mouse.y <= rail.y + rail.height;
                    const inWifi = wifiMenu.visible && mouse.x >= wifiMenu.x && mouse.x <= wifiMenu.x + wifiMenu.width && mouse.y >= wifiMenu.y && mouse.y <= wifiMenu.y + wifiMenu.height;
                    const inBt = btMenu.visible && mouse.x >= btMenu.x && mouse.x <= btMenu.x + btMenu.width && mouse.y >= btMenu.y && mouse.y <= btMenu.y + btMenu.height;
                    if (!inRail && !inWifi && !inBt) {
                        root.closeMenus();
                        root.sidebarExpanded = false;
                        win.powerOpen = false;
                        expandT.stop(); collapseT.stop();
                    }
                }
            }

            property bool expanded: root.sidebarExpanded
            property bool shown: false
            property bool powerOpen: false
            Component.onCompleted: { shown = true; root.sidebarExpanded = false; }
            onExpandedChanged: root.sidebarExpanded = expanded

            property bool railHover: false
            property bool menuHover: false
            Timer { id: expandT;   interval: 120; onTriggered: root.sidebarExpanded = true }
            Timer { id: collapseT; interval: 180; onTriggered: { root.sidebarExpanded = false; win.powerOpen = false; root.closeMenus(); win.railHover = false; win.menuHover = false; } }
            Timer { id: closePower; interval: 5000; onTriggered: win.powerOpen = false }
            onPowerOpenChanged: if (powerOpen) closePower.restart()

            Rectangle {
                id: rail
                anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
                anchors.leftMargin: win.shown ? 0 : -width
                width: win.expanded ? root.wideW : root.slimW
                clip: true
                color: root.pal.rail
                Behavior on color { ColorAnimation { duration: 300 } }
                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on anchors.leftMargin { NumberAnimation { duration: 650; easing.type: Easing.OutExpo } }

                HoverHandler {
                    onHoveredChanged: {
                        win.railHover = hovered;
                        if (hovered) { collapseT.stop(); if (!root.sidebarExpanded) expandT.restart(); }
                        else if (!win.menuHover) { expandT.stop(); collapseT.restart(); }
                    }
                }

                // hairline on the inner edge
                Rectangle {
                    width: 1
                    anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                    color: Qt.rgba(1, 1, 1, 0.07)
                }

                ColumnLayout {
                    anchors { fill: parent; topMargin: 16; bottomMargin: 14; leftMargin: 8; rightMargin: 8 }
                    spacing: 10

                    // ── clocks: stacked time + cookie clock ──
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: false
                        Layout.preferredHeight: win.expanded ? 110 : 84
                        Behavior on Layout.preferredHeight { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                        spacing: 0

                        Tile {
                            idx: 0; shown: win.shown
                            color: root.pal.a
                            radius: win.expanded ? 30 : 22
                            Behavior on radius { NumberAnimation { duration: 280 } }
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Column {
                                anchors.centerIn: parent
                                spacing: win.expanded ? -8 : -5
                                Behavior on spacing { NumberAnimation { duration: 280 } }
                                Text {
                                    text: Qt.formatDateTime(clock.date, "hh")
                                    font.pixelSize: win.expanded ? 38 : 25; font.weight: Font.Black
                                    Behavior on font.pixelSize { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                    color: root.pal.ink
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                                Text {
                                    text: Qt.formatDateTime(clock.date, "mm")
                                    font.pixelSize: win.expanded ? 38 : 25; font.weight: Font.Black
                                    Behavior on font.pixelSize { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                    color: root.fade(root.pal.ink, 0.45)
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                                Item { width: 1; height: 6 }
                                Text {
                                    text: Qt.formatDateTime(clock.date, "ddd").toUpperCase() + " " + Qt.formatDateTime(clock.date, "d")
                                    font.pixelSize: win.expanded ? 11 : 9; font.weight: Font.Bold; font.letterSpacing: 1
                                    color: root.fade(root.pal.ink, 0.65)
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }
                        }
                        Item {
                            visible: opacity > 0.01
                            opacity: (win.shown && win.expanded) ? 1 : 0
                            scale: win.expanded ? 1 : 0.6
                            Behavior on opacity { NumberAnimation { duration: 320 } }
                            Behavior on scale   { NumberAnimation { duration: 450; easing.type: Easing.OutBack } }
                            Layout.preferredWidth: win.expanded ? 104 : 0
                            Layout.leftMargin: win.expanded ? 8 : 0
                            Layout.fillHeight: true
                            Behavior on Layout.preferredWidth { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                            Behavior on Layout.leftMargin { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                            CookieClock {
                                anchors.centerIn: parent
                                width: 100; height: 100
                                hours: clock.hours; minutes: clock.minutes
                                cookie: root.pal.b; ink: root.pal.ink; accent: root.pal.acc
                            }
                        }
                    }

                    // ── weather ──
                    Tile {
                        idx: 2; shown: win.shown
                        color: root.pal.c
                        radius: win.expanded ? 30 : 22
                        Behavior on radius { NumberAnimation { duration: 280 } }
                        Layout.fillWidth: true
                        Layout.preferredHeight: win.expanded ? 76 : 62
                        Behavior on Layout.preferredHeight { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                        Column {
                            anchors.centerIn: parent
                            spacing: 1
                            opacity: win.expanded ? 0 : 1
                            visible: opacity > 0.01
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                            Item {
                                width: 40; height: 30; anchors.horizontalCenter: parent.horizontalCenter
                                WeatherIcon { anchors.centerIn: parent; kind: root.wxKind; scale: 0.58 }
                            }
                            Text { text: root.temp + "°"; font.pixelSize: 16; font.weight: Font.Bold; color: root.pal.ink; anchors.horizontalCenter: parent.horizontalCenter }
                        }
                        Row {
                            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 8
                            opacity: win.expanded ? 1 : 0
                            visible: opacity > 0.01
                            Behavior on opacity { NumberAnimation { duration: 220 } }
                            Item {
                                width: 56; height: 44; anchors.verticalCenter: parent.verticalCenter
                                WeatherIcon { anchors.centerIn: parent; kind: root.wxKind; scale: 0.82 }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                Text { text: root.temp + "°"; font.pixelSize: 30; font.weight: Font.Black; color: root.pal.ink }
                                Text { text: root.wxDesc; font.pixelSize: 11; color: root.fade(root.pal.ink, 0.65); width: 124; elide: Text.ElideRight }
                            }
                        }
                    }

                    // ── system: concentric rings ──
                    Tile {
                        idx: 3; shown: win.shown
                        color: root.pal.surf
                        radius: win.expanded ? 30 : 22
                        Behavior on radius { NumberAnimation { duration: 280 } }
                        Layout.fillWidth: true
                        Layout.preferredHeight: win.expanded ? 104 : 56
                        Behavior on Layout.preferredHeight { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                        Concentric {
                            id: rings
                            width: win.expanded ? 80 : 40; height: width
                            anchors.verticalCenter: parent.verticalCenter
                            x: win.expanded ? 14 : (parent.width - width) / 2
                            Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                            Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                            v1: root.cpu; v2: root.ram; v3: root.disk
                            c1: root.pal.a; c2: root.pal.acc; c3: root.pal.c
                        }
                        Column {
                            anchors { left: parent.left; leftMargin: 110; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                            spacing: 9
                            opacity: win.expanded ? 1 : 0
                            visible: opacity > 0.01
                            Behavior on opacity { NumberAnimation { duration: 220 } }
                            Repeater {
                                model: [
                                    { n: "CPU",     v: root.cpu,  c: root.pal.a },
                                    { n: "RAM",     v: root.ram,  c: root.pal.acc },
                                    { n: "Storage", v: root.disk, c: root.pal.c }
                                ]
                                Item {
                                    required property var modelData
                                    width: parent.width; height: 16
                                    Rectangle { width: 8; height: 8; radius: 4; color: modelData.c; anchors.verticalCenter: parent.verticalCenter }
                                    Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: modelData.n; font.pixelSize: 12; color: root.pal.dim }
                                    Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: modelData.v + "%"; font.pixelSize: 12; font.weight: Font.Bold; color: root.pal.text }
                                }
                            }
                        }
                    }

                    // ── battery (only if present) ──
                    Tile {
                        idx: 4; shown: win.shown
                        visible: root.battery >= 0
                        color: root.pal.surf
                        radius: win.expanded ? 22 : 18
                        Behavior on radius { NumberAnimation { duration: 280 } }
                        Layout.fillWidth: true
                        Layout.preferredHeight: win.expanded ? 42 : 46
                        Behavior on Layout.preferredHeight { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                        clip: true

                        Rectangle {
                            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                            width: parent.width * Math.max(0, root.battery) / 100
                            color: root.fade(root.battery <= 20 && !root.charging ? "#FF6B7A" : root.pal.acc, 0.38)
                            Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                        }
                        Column {
                            anchors.centerIn: parent
                            opacity: win.expanded ? 0 : 1
                            visible: opacity > 0.01
                            Behavior on opacity { NumberAnimation { duration: 160 } }
                            Ic { text: root.charging ? "bolt" : "battery_full"; font.pixelSize: 15; color: root.pal.text; anchors.horizontalCenter: parent.horizontalCenter }
                            Text { text: root.battery; font.pixelSize: 12; font.weight: Font.Bold; color: root.pal.text; anchors.horizontalCenter: parent.horizontalCenter }
                        }
                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            opacity: win.expanded ? 1 : 0
                            visible: opacity > 0.01
                            Behavior on opacity { NumberAnimation { duration: 220 } }
                            Ic { text: root.charging ? "bolt" : "battery_full"; font.pixelSize: 20; color: root.pal.text; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: root.battery + "%" + (root.charging ? "  charging" : ""); font.pixelSize: 14; font.weight: Font.Bold; color: root.pal.text; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }

                    // ── toggles + volume ──
                    Tile {
                        idx: 5; shown: win.shown
                        color: root.pal.surf
                        radius: win.expanded ? 30 : 22
                        Behavior on radius { NumberAnimation { duration: 280 } }
                        Layout.fillWidth: true
                        Layout.preferredHeight: ctlCol.implicitHeight + 20
                        Behavior on Layout.preferredHeight { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                        Column {
                            id: ctlCol
                            anchors.centerIn: parent
                            spacing: 12

                            Grid {
                                anchors.horizontalCenter: parent.horizontalCenter
                                columns: win.expanded ? 4 : 1
                                spacing: win.expanded ? 8 : 6
                                Dial {
                                    width: win.expanded ? 44 : 36; height: width
                                    icon: root.wifiOn ? "wifi" : "wifi_off"; on: root.wifiOn || root.wifiMenuOpen
                                    accent: root.pal.a; ink: root.pal.ink; offInk: root.pal.text
                                    onClicked: {
                                        expandT.stop(); collapseT.stop();
                                        root.sidebarExpanded = true;
                                        root.btMenuOpen = false;
                                        root.wifiMenuOpen = !root.wifiMenuOpen;
                                        if (root.wifiMenuOpen) root.refreshWifi();
                                    }
                                }
                                Dial {
                                    width: win.expanded ? 44 : 36; height: width
                                    icon: root.btOn ? "bluetooth" : "bluetooth_disabled"; on: root.btOn || root.btMenuOpen
                                    accent: root.pal.b; ink: root.pal.ink; offInk: root.pal.text
                                    onClicked: {
                                        expandT.stop(); collapseT.stop();
                                        root.sidebarExpanded = true;
                                        root.wifiMenuOpen = false;
                                        root.btMenuOpen = !root.btMenuOpen;
                                        if (root.btMenuOpen) root.refreshBt();
                                    }
                                }
                                Dial {
                                    width: win.expanded ? 44 : 36; height: width
                                    icon: root.dnd ? "do_not_disturb_on" : "notifications"; on: root.dnd
                                    accent: root.pal.c; ink: root.pal.ink; offInk: root.pal.text
                                    onClicked: root.dnd = !root.dnd
                                }
                                Dial {
                                    width: win.expanded ? 44 : 36; height: width
                                    icon: (root.muted || root.volume === 0) ? "volume_off" : root.volume < 0.5 ? "volume_down" : "volume_up"
                                    on: !root.muted
                                    accent: root.pal.acc; ink: root.pal.ink; offInk: root.pal.text
                                    onClicked: { root.muted = !root.muted; root.sh(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]); }
                                    onScrolled: dir => root.setVol(root.volume + dir * 0.04)
                                }
                            }

                            // volume slider (expanded only)
                            Item {
                                width: 184
                                height: win.expanded ? 26 : 0
                                opacity: win.expanded ? 1 : 0
                                visible: opacity > 0.01
                                Behavior on height  { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                Behavior on opacity { NumberAnimation { duration: 220 } }

                                Rectangle {
                                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                                    height: 22; radius: 11
                                    color: Qt.rgba(1, 1, 1, 0.09)
                                    clip: true
                                    Rectangle {
                                        height: parent.height; radius: 11
                                        width: Math.max(height, parent.width * (root.muted ? 0 : root.volume))
                                        color: root.pal.acc
                                        Behavior on width { enabled: !vma.pressed; NumberAnimation { duration: 160 } }
                                    }
                                    Ic {
                                        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
                                        text: "volume_up"; font.pixelSize: 14; color: root.pal.ink
                                    }
                                    Text {
                                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                        text: Math.round((root.muted ? 0 : root.volume) * 100)
                                        font.pixelSize: 11; font.weight: Font.Bold; color: root.pal.text
                                    }
                                    MouseArea {
                                        id: vma
                                        anchors.fill: parent
                                        onPressed: m => { root.dragging = true; root.setVol(m.x / width); }
                                        onPositionChanged: m => { if (pressed) root.setVol(m.x / width); }
                                        onReleased: { root.dragging = false; volTimer.restart(); }
                                        onWheel: w => root.setVol(root.volume + (w.angleDelta.y > 0 ? 0.04 : -0.04))
                                    }
                                }
                            }
                        }
                    }

                    // ── now playing (expanded + a player exists) ──
                    Tile {
                        idx: 6; shown: win.shown && win.expanded && root.player !== null
                        visible: opacity > 0.01
                        color: root.pal.a
                        radius: 30
                        Layout.fillWidth: true
                        Layout.preferredHeight: (win.expanded && root.player !== null) ? 92 : 0
                        Behavior on Layout.preferredHeight { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                        clip: true

                        Column {
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                            spacing: 1
                            Text {
                                width: parent.width; elide: Text.ElideRight
                                text: root.player ? (root.player.trackTitle || "Nothing playing") : ""
                                font.pixelSize: 14; font.weight: Font.Bold; color: root.pal.ink
                            }
                            Text {
                                width: parent.width; elide: Text.ElideRight
                                text: root.player ? (root.player.trackArtist || "") : ""
                                font.pixelSize: 11; color: root.fade(root.pal.ink, 0.65)
                            }
                        }
                        Row {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 }
                            spacing: 10
                            Dial {
                                width: 34; height: 34; icon: "skip_previous"; on: false
                                offBg: root.fade(root.pal.ink, 0.12); offInk: root.pal.ink
                                onClicked: if (root.player) root.player.previous()
                            }
                            Dial {
                                width: 40; height: 40
                                icon: (root.player && root.player.isPlaying) ? "pause" : "play_arrow"
                                on: root.player ? root.player.isPlaying : false
                                accent: root.pal.ink; ink: root.pal.a
                                offBg: root.pal.ink; offInk: root.pal.a
                                onClicked: if (root.player) root.player.togglePlaying()
                            }
                            Dial {
                                width: 34; height: 34; icon: "skip_next"; on: false
                                offBg: root.fade(root.pal.ink, 0.12); offInk: root.pal.ink
                                onClicked: if (root.player) root.player.next()
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    // ── quick info ──
                    Tile {
                        idx: 7; shown: win.shown
                        color: root.pal.surf
                        radius: win.expanded ? 22 : 16
                        Behavior on radius { NumberAnimation { duration: 280 } }
                        Layout.fillWidth: true
                        Layout.preferredHeight: win.expanded ? 72 : 56
                        Behavior on Layout.preferredHeight { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                        clip: true
                        Column {
                            anchors.centerIn: parent
                            spacing: win.expanded ? 4 : 2
                            Ic { text: "keyboard_arrow_up"; font.pixelSize: 16; color: root.pal.dim; anchors.horizontalCenter: parent.horizontalCenter; visible: !win.expanded }
                            Text { text: Qt.formatDateTime(clock.date, "ddd"); font.pixelSize: win.expanded ? 13 : 10; font.weight: Font.DemiBold; color: root.pal.text; anchors.horizontalCenter: parent.horizontalCenter }
                            Text { text: Qt.formatDateTime(clock.date, win.expanded ? "MMMM d" : "d"); font.pixelSize: win.expanded ? 12 : 14; font.weight: Font.Bold; color: root.pal.acc; anchors.horizontalCenter: parent.horizontalCenter }
                            Text { visible: win.expanded; text: root.wifiOn ? "Wi-Fi on" : "Wi-Fi off"; font.pixelSize: 10; color: root.pal.dim; anchors.horizontalCenter: parent.horizontalCenter }
                        }
                    }

                    // ── power ──
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: flyout.height + (flyout.height > 0 ? 8 : 0) + 44
                        Behavior on Layout.preferredHeight { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }

                        Item {
                            id: flyout
                            width: parent.width
                            height: win.powerOpen ? 3 * 38 + 2 * 8 : 0
                            clip: true
                            opacity: win.powerOpen ? 1 : 0
                            Behavior on height  { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                            Column {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 8
                                Dial { width: 38; height: 38; icon: "lock"; on: true; accent: root.pal.b; ink: root.pal.ink
                                    onClicked: { win.powerOpen = false; root.sh(["loginctl", "lock-session"]); } }
                                Dial { width: 38; height: 38; icon: "restart_alt"; on: true; accent: root.pal.c; ink: root.pal.ink
                                    onClicked: root.sh(["systemctl", "reboot"]) }
                                Dial { width: 38; height: 38; icon: "power_settings_new"; on: true; accent: "#FF8A98"; ink: "#3B0B12"
                                    onClicked: root.sh(["systemctl", "poweroff"]) }
                            }
                        }
                        Rectangle {
                            width: 44; height: 44
                            radius: win.powerOpen ? 22 : 16
                            Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                            color: root.pal.acc
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                            scale: pma.pressed ? 0.9 : 1
                            Behavior on scale { NumberAnimation { duration: 110 } }
                            Ic { anchors.centerIn: parent; text: win.powerOpen ? "close" : "power_settings_new"; font.pixelSize: 22; color: root.pal.ink }
                            MouseArea { id: pma; anchors.fill: parent; onClicked: win.powerOpen = !win.powerOpen }
                        }
                    }
                }
            }

            // ── Wi-Fi menu ──
            Rectangle {
                id: wifiMenu
                property bool open: root.wifiMenuOpen && win.expanded
                property real t: open ? 1 : 0
                Behavior on t { NumberAnimation { duration: wifiMenu.open ? 260 : 170; easing.type: wifiMenu.open ? Easing.OutCubic : Easing.InCubic } }
                visible: t > 0.01
                opacity: t
                scale: 0.97 + t * 0.03
                transformOrigin: Item.TopLeft
                x: rail.x + rail.width + 6 - (1 - t) * 8
                y: 120
                width: 290
                height: Math.min(420, wifiCol.implicitHeight + 24)
                radius: 24
                color: Qt.rgba(0.10, 0.12, 0.17, 0.98)
                border.color: Qt.rgba(1,1,1,0.08)
                border.width: 1
                clip: true

                HoverHandler { onHoveredChanged: { win.menuHover = hovered; if (hovered) collapseT.stop(); else if (!win.railHover) collapseT.restart(); } }
                Rectangle { anchors.fill: parent; radius: parent.radius; gradient: Gradient { GradientStop { position: 0.0; color: Qt.rgba(1,1,1,0.05) } GradientStop { position: 1.0; color: "transparent" } } }

                Column {
                    id: wifiCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                    spacing: 10

                    Row {
                        width: parent.width; spacing: 10
                        Rectangle {
                            width: 36; height: 36; radius: 12
                            color: root.fade(root.pal.acc, root.wifiOn ? 0.22 : 0.10)
                            Ic { anchors.centerIn: parent; text: root.wifiOn ? "wifi" : "wifi_off"; font.pixelSize: 20; color: root.wifiOn ? root.pal.acc : root.pal.dim }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 130
                            Text { text: "Wi-Fi"; font.pixelSize: 15; font.weight: Font.DemiBold; color: root.pal.text }
                            Text { text: root.wifiOn ? (root.wifiScanning ? "Scanning nearby networks" : "Available networks") : "Turned off"; font.pixelSize: 11; color: root.pal.dim; elide: Text.ElideRight; width: parent.width }
                        }
                        Rectangle {
                            width: 52; height: 30; radius: 15
                            color: root.wifiOn ? root.pal.acc : Qt.rgba(1,1,1,0.12)
                            Behavior on color { ColorAnimation { duration: 180 } }
                            Rectangle { width: 24; height: 24; radius: 12; color: "white"; y: 3; x: root.wifiOn ? 25 : 3; Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutBack } } }
                            MouseArea { anchors.fill: parent; onClicked: { root.wifiOn = !root.wifiOn; root.sh(["nmcli","radio","wifi",root.wifiOn?"on":"off"]); if(root.wifiOn) root.refreshWifi(); } }
                        }
                    }

                    Row {
                        width: parent.width; spacing: 8
                        Rectangle {
                            height: 24; radius: 12; color: Qt.rgba(1,1,1,0.06)
                            width: statusWText.implicitWidth + 16
                            Text { id: statusWText; anchors.centerIn: parent; text: root.wifiScanning ? "Scanning" : (root.wifiNetworks.length + " found"); font.pixelSize: 10; font.weight: Font.Medium; color: root.pal.dim }
                        }
                        Item { width: 1; height: 1 }
                        Rectangle {
                            width: 30; height: 30; radius: 10; color: refMa.containsMouse ? Qt.rgba(1,1,1,0.10) : Qt.rgba(1,1,1,0.04)
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Ic { anchors.centerIn: parent; text: "refresh"; font.pixelSize: 17; color: root.pal.text; rotation: root.wifiScanning ? 360 : 0; Behavior on rotation { NumberAnimation { duration: 900; easing.type: Easing.Linear } } }
                            MouseArea { id: refMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.refreshWifi() }
                        }
                    }

                    Flickable {
                        width: parent.width
                        height: Math.min(280, wifiList.implicitHeight)
                        contentHeight: wifiList.implicitHeight
                        clip: true; boundsBehavior: Flickable.StopAtBounds
                        Column {
                            id: wifiList; width: parent.width; spacing: 6
                            Repeater {
                                model: root.wifiNetworks
                                delegate: Rectangle {
                                    required property var modelData
                                    width: wifiList.width; height: 52; radius: 14
                                    color: wNetMa.containsMouse ? Qt.rgba(1,1,1,0.08) : (modelData.inUse ? root.fade(root.pal.acc, 0.16) : Qt.rgba(1,1,1,0.03))
                                    border.width: modelData.inUse ? 1 : 0
                                    border.color: root.fade(root.pal.acc, 0.25)
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Row {
                                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                        spacing: 10
                                        Rectangle {
                                            width: 30; height: 30; radius: 10; anchors.verticalCenter: parent.verticalCenter
                                            color: modelData.inUse ? root.fade(root.pal.acc, 0.20) : Qt.rgba(1,1,1,0.05)
                                            Ic { anchors.centerIn: parent; text: modelData.signal > 66 ? "signal_wifi_4_bar" : modelData.signal > 33 ? "network_wifi_3_bar" : "network_wifi_1_bar"; font.pixelSize: 17; color: modelData.inUse ? root.pal.acc : root.pal.text }
                                        }
                                        Column {
                                            anchors.verticalCenter: parent.verticalCenter; width: parent.width - 92
                                            Text { text: modelData.ssid; font.pixelSize: 13; font.weight: modelData.inUse ? Font.DemiBold : Font.Normal; color: root.pal.text; elide: Text.ElideRight; width: parent.width }
                                            Text { text: modelData.inUse ? "Connected" : (modelData.security && modelData.security !== "--" ? "Secured network" : "Open network"); font.pixelSize: 10; color: root.pal.dim; elide: Text.ElideRight; width: parent.width }
                                        }
                                        Text { text: modelData.signal + "%"; font.pixelSize: 10; color: root.pal.dim; anchors.verticalCenter: parent.verticalCenter }
                                        Ic { text: modelData.security && modelData.security !== "--" ? "lock" : "lock_open"; font.pixelSize: 14; color: root.pal.dim; anchors.verticalCenter: parent.verticalCenter }
                                    }
                                    MouseArea { id: wNetMa; anchors.fill: parent; hoverEnabled: true; onClicked: { if (modelData.inUse) return; root.sh(["nmcli","dev","wifi","connect",modelData.ssid]); root.wifiMenuOpen = false; } }
                                }
                            }
                            Rectangle {
                                visible: root.wifiNetworks.length === 0 && !root.wifiScanning
                                width: wifiList.width; height: 72; radius: 14; color: Qt.rgba(1,1,1,0.03)
                                Column {
                                    anchors.centerIn: parent; spacing: 4
                                    Ic { text: root.wifiOn ? "wifi_find" : "wifi_off"; font.pixelSize: 22; color: root.pal.dim; anchors.horizontalCenter: parent.horizontalCenter }
                                    Text { text: root.wifiOn ? "No networks found" : "Wi-Fi is off"; font.pixelSize: 12; color: root.pal.dim; anchors.horizontalCenter: parent.horizontalCenter }
                                }
                            }
                        }
                    }
                }
            }

            // ── Bluetooth menu ──
            Rectangle {
                id: btMenu
                property bool open: root.btMenuOpen && win.expanded
                property real t: open ? 1 : 0
                Behavior on t { NumberAnimation { duration: btMenu.open ? 260 : 170; easing.type: btMenu.open ? Easing.OutCubic : Easing.InCubic } }
                visible: t > 0.01
                opacity: t
                scale: 0.97 + t * 0.03
                transformOrigin: Item.TopLeft
                x: rail.x + rail.width + 6 - (1 - t) * 8
                y: 176
                width: 290
                height: Math.min(380, btCol.implicitHeight + 24)
                radius: 24
                color: Qt.rgba(0.10, 0.12, 0.17, 0.98)
                border.color: Qt.rgba(1,1,1,0.08)
                border.width: 1
                clip: true

                HoverHandler { onHoveredChanged: { win.menuHover = hovered; if (hovered) collapseT.stop(); else if (!win.railHover) collapseT.restart(); } }
                Rectangle { anchors.fill: parent; radius: parent.radius; gradient: Gradient { GradientStop { position: 0.0; color: Qt.rgba(1,1,1,0.05) } GradientStop { position: 1.0; color: "transparent" } } }

                Column {
                    id: btCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                    spacing: 10

                    Row {
                        width: parent.width; spacing: 10
                        Rectangle {
                            width: 36; height: 36; radius: 12
                            color: root.fade(root.pal.acc, root.btOn ? 0.22 : 0.10)
                            Ic { anchors.centerIn: parent; text: root.btOn ? "bluetooth" : "bluetooth_disabled"; font.pixelSize: 20; color: root.btOn ? root.pal.acc : root.pal.dim }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 130
                            Text { text: "Bluetooth"; font.pixelSize: 15; font.weight: Font.DemiBold; color: root.pal.text }
                            Text { text: root.btOn ? (root.btScanning ? "Scanning for devices" : "Paired & nearby devices") : "Turned off"; font.pixelSize: 11; color: root.pal.dim; elide: Text.ElideRight; width: parent.width }
                        }
                        Rectangle {
                            width: 52; height: 30; radius: 15
                            color: root.btOn ? root.pal.acc : Qt.rgba(1,1,1,0.12)
                            Behavior on color { ColorAnimation { duration: 180 } }
                            Rectangle { width: 24; height: 24; radius: 12; color: "white"; y: 3; x: root.btOn ? 25 : 3; Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutBack } } }
                            MouseArea { anchors.fill: parent; onClicked: { root.btOn = !root.btOn; root.sh(["bluetoothctl","power",root.btOn?"on":"off"]); if(root.btOn) root.refreshBt(); } }
                        }
                    }

                    Row {
                        width: parent.width; spacing: 8
                        Rectangle {
                            height: 24; radius: 12; color: Qt.rgba(1,1,1,0.06)
                            width: statusBText.implicitWidth + 16
                            Text { id: statusBText; anchors.centerIn: parent; text: root.btScanning ? "Scanning" : (root.btDevices.length + " devices"); font.pixelSize: 10; font.weight: Font.Medium; color: root.pal.dim }
                        }
                        Item { width: 1; height: 1 }
                        Rectangle {
                            width: 30; height: 30; radius: 10; color: refBtMa.containsMouse ? Qt.rgba(1,1,1,0.10) : Qt.rgba(1,1,1,0.04)
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Ic { anchors.centerIn: parent; text: "refresh"; font.pixelSize: 17; color: root.pal.text; rotation: root.btScanning ? 360 : 0; Behavior on rotation { NumberAnimation { duration: 900; easing.type: Easing.Linear } } }
                            MouseArea { id: refBtMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.refreshBt() }
                        }
                    }

                    Flickable {
                        width: parent.width
                        height: Math.min(240, btList.implicitHeight)
                        contentHeight: btList.implicitHeight
                        clip: true; boundsBehavior: Flickable.StopAtBounds
                        Column {
                            id: btList; width: parent.width; spacing: 6
                            Repeater {
                                model: root.btDevices
                                delegate: Rectangle {
                                    required property var modelData
                                    width: btList.width; height: 52; radius: 14
                                    color: btDevMa.containsMouse ? Qt.rgba(1,1,1,0.08) : (modelData.connected ? root.fade(root.pal.acc, 0.16) : Qt.rgba(1,1,1,0.03))
                                    border.width: modelData.connected ? 1 : 0
                                    border.color: root.fade(root.pal.acc, 0.25)
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Row {
                                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                        spacing: 10
                                        Rectangle {
                                            width: 30; height: 30; radius: 10; anchors.verticalCenter: parent.verticalCenter
                                            color: modelData.connected ? root.fade(root.pal.acc, 0.20) : Qt.rgba(1,1,1,0.05)
                                            Ic { anchors.centerIn: parent; text: modelData.connected ? "bluetooth_connected" : "bluetooth"; font.pixelSize: 17; color: modelData.connected ? root.pal.acc : root.pal.text }
                                        }
                                        Column {
                                            anchors.verticalCenter: parent.verticalCenter; width: parent.width - 56
                                            Text { text: modelData.name; font.pixelSize: 13; font.weight: modelData.connected ? Font.DemiBold : Font.Normal; color: root.pal.text; elide: Text.ElideRight; width: parent.width }
                                            Text { text: modelData.connected ? "Connected · tap to disconnect" : "Tap to connect"; font.pixelSize: 10; color: root.pal.dim; elide: Text.ElideRight; width: parent.width }
                                        }
                                    }
                                    MouseArea {
                                        id: btDevMa; anchors.fill: parent; hoverEnabled: true
                                        onClicked: {
                                            if (modelData.connected) root.sh(["bluetoothctl","disconnect",modelData.mac]);
                                            else root.sh(["bluetoothctl","connect",modelData.mac]);
                                            root.btMenuOpen = false;
                                            btRefreshTimer.restart();
                                        }
                                    }
                                }
                            }
                            Rectangle {
                                visible: root.btDevices.length === 0 && !root.btScanning
                                width: btList.width; height: 72; radius: 14; color: Qt.rgba(1,1,1,0.03)
                                Column {
                                    anchors.centerIn: parent; spacing: 4
                                    Ic { text: root.btOn ? "bluetooth_searching" : "bluetooth_disabled"; font.pixelSize: 22; color: root.pal.dim; anchors.horizontalCenter: parent.horizontalCenter }
                                    Text { text: root.btOn ? "No devices found" : "Bluetooth is off"; font.pixelSize: 12; color: root.pal.dim; anchors.horizontalCenter: parent.horizontalCenter }
                                }
                            }
                        }
                    }
                }
            }
            Timer { id: btRefreshTimer; interval: 1500; onTriggered: root.refreshBt() }
        }
    }
}
