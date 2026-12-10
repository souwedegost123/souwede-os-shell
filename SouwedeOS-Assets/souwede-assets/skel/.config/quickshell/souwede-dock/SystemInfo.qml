pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Live system info. Everything here is read from the real system:
//   CPU / RAM / uptime / temp  -> /proc and /sys (every 2 s)
//   Wi-Fi                      -> nmcli          (every 6 s)
//   Brightness                 -> brightnessctl  (every 6 s)
//   Airplane mode              -> rfkill         (every 6 s)
Singleton {
    id: root

    property real cpu: 0
    property real memUsed: 0      // GB
    property real memTotal: 0     // GB
    readonly property real mem: memTotal > 0 ? memUsed / memTotal : 0
    property real tempC: -1
    property string uptime: ""

    property string ssid: ""
    property int wifiSignal: 0
    property bool wifiEnabled: true
    property bool airplane: false

    property real brightness: 0.5
    property bool brightnessAvailable: false
    property bool brightnessLocked: false

    property var _prev: null

    // ---------- parsers ----------
    function parseStats(t) {
        const lines = t.split("\n");
        let avail = 0;
        for (const ln of lines) {
            if (ln.startsWith("cpu ")) {
                const p = ln.trim().split(/\s+/).slice(1).map(Number);
                const idle = p[3] + (p[4] || 0);
                const total = p.reduce((a, b) => a + b, 0);
                if (root._prev) {
                    const dt = total - root._prev.total;
                    const di = idle - root._prev.idle;
                    if (dt > 0) root.cpu = Math.max(0, Math.min(1, 1 - di / dt));
                }
                root._prev = { total: total, idle: idle };
            } else if (ln.startsWith("MemTotal:")) {
                root.memTotal = parseInt(ln.split(/\s+/)[1]) / 1048576;
            } else if (ln.startsWith("MemAvailable:")) {
                avail = parseInt(ln.split(/\s+/)[1]) / 1048576;
            } else if (ln.startsWith("UP ")) {
                const s = Math.floor(parseFloat(ln.slice(3)));
                const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
                root.uptime = d > 0 ? d + "d " + h + "h" : (h > 0 ? h + "h " + m + "m" : m + "m");
            } else if (ln.startsWith("T ")) {
                const v = parseInt(ln.slice(2));
                root.tempC = isNaN(v) ? -1 : v / 1000;
            }
        }
        root.memUsed = Math.max(0, root.memTotal - avail);
    }

    function parseNet(t) {
        const lines = t.trim().split("\n").filter(l => l.length > 0);
        let ssid = "", sig = 0;
        for (const ln of lines) {
            if (ln.startsWith("yes:")) {
                const parts = ln.split(":");
                sig = parseInt(parts[parts.length - 1]) || 0;
                ssid = parts.slice(1, -1).join(":").replace(/\\:/g, ":");
            } else if (ln === "enabled") root.wifiEnabled = true;
            else if (ln === "disabled") root.wifiEnabled = false;
        }
        root.ssid = ssid;
        root.wifiSignal = sig;
    }

    // ---------- actions ----------
    function toggleWifi() {
        const on = !root.wifiEnabled;
        root.wifiEnabled = on;
        Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]);
        recheck.restart();
    }
    function toggleAirplane() {
        root.airplane = !root.airplane;
        Quickshell.execDetached(["rfkill", root.airplane ? "block" : "unblock", "all"]);
        recheck.restart();
    }
    function setBrightness(v) {
        root.brightness = Math.max(0.01, Math.min(1, v));
        brTimer.restart();
    }
    function pollSlow() {
        if (!net.running) net.running = true;
        if (!bri.running) bri.running = true;
        if (!rf.running) rf.running = true;
    }

    // ---------- processes ----------
    Process {
        id: stats
        command: ["sh", "-c",
            "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; " +
            "echo \"UP $(cut -d' ' -f1 /proc/uptime)\"; " +
            "echo \"T $(cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -n1)\""]
        stdout: StdioCollector { onStreamFinished: root.parseStats(text) }
    }
    Process {
        id: net
        command: ["sh", "-c",
            "nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi 2>/dev/null | grep '^yes' | head -n1; nmcli radio wifi 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.parseNet(text) }
    }
    Process {
        id: bri
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | head -n1 | cut -d, -f4"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(text);
                root.brightnessAvailable = !isNaN(v);
                if (!isNaN(v) && !root.brightnessLocked && !brTimer.running) root.brightness = v / 100;
            }
        }
    }
    Process {
        id: rf
        command: ["sh", "-c",
            "o=$(rfkill -n -o SOFT 2>/dev/null); case \"$o\" in *unblocked*|\"\") echo off;; *) echo on;; esac"]
        stdout: StdioCollector { onStreamFinished: root.airplane = text.trim() === "on" }
    }

    // ---------- timers ----------
    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!stats.running) stats.running = true
    }
    Timer {
        interval: 6000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { if (!net.running) net.running = true; if (!rf.running) rf.running = true; }
    }
    Timer {
        interval: 1500; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!bri.running) bri.running = true
    }
    Timer { id: recheck; interval: 1500; onTriggered: root.pollSlow() }
    Timer {
        id: brTimer
        interval: 80
        onTriggered: Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(root.brightness * 100) + "%"])
    }
}
