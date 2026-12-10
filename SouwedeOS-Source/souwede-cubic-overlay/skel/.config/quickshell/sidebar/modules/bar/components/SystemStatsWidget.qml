import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: 4

    property real cpu: 0
    property real ram: 0
    property int battery: 100
    property bool charging: false
    property bool hasBattery: false
    property var prev: null

    function parse(text): void {
        const l = text.trim().split("\n");
        if (l.length < 3) return;
        const f = l[0].trim().split(/\s+/).slice(1).map(Number);
        const idle = f[3] + (f[4] || 0);
        const total = f.reduce((a, b) => a + b, 0);
        if (prev) {
            const dt = total - prev.total, di = idle - prev.idle;
            if (dt > 0) cpu = Math.max(0, Math.min(1, 1 - di / dt));
        }
        prev = { total: total, idle: idle };
        const mt = parseInt(l[1].replace(/\D+/g, ""));
        const ma = parseInt(l[2].replace(/\D+/g, ""));
        if (mt > 0) ram = 1 - ma / mt;
        const batCap = (l[3] || "").trim();
        const batStat = (l[4] || "").trim();
        hasBattery = batCap !== "" && !isNaN(parseInt(batCap));
        if (hasBattery) battery = parseInt(batCap);
        charging = batStat === "Charging";
    }

    Process {
        id: proc
        command: ["sh", "-c", "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable)' /proc/meminfo; cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1; cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1"]
        stdout: StdioCollector { onStreamFinished: root.parse(text) }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: proc.running = true }

    Dial {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 60
        value: root.cpu
        label: "CPU"
        accent: Colours.palette.m3secondaryContainer
        accentText: Colours.palette.m3onSecondaryContainer
    }
    Dial {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 60
        value: root.ram
        label: "RAM"
        accent: Colours.palette.m3tertiaryContainer
        accentText: Colours.palette.m3onTertiaryContainer
    }
    Dial {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 60
        visible: root.hasBattery
        value: root.battery / 100
        label: root.charging ? "CHG" : "BAT"
        accent: Colours.palette.m3primaryContainer
        accentText: Colours.palette.m3onPrimaryContainer
    }
}
