//@ pragma UseQApplication
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

ShellRoot {
    id: root
    property bool open: false
    property string page: "style"
    property real volume: Pipewire.defaultAudioSink?.audio?.volume ?? 0
    property bool muted: Pipewire.defaultAudioSink?.audio?.muted ?? false
    property real brightness: 0.5
    property bool wifiOn: true
    property bool btOn: false
    property var wifiNetworks: []
    property var btDevices: []
    property bool wifiScanning: false
    property bool btScanning: false
    property string currentWifi: ""
    property string hostname: ""
    property string osName: ""

    function toggle() { open = !open }
    function show() { open = true }
    function hide() { open = false }
    function sh(cmd) { Quickshell.execDetached(cmd); }

    IpcHandler {
        target: "settings"
        function toggle(): void { root.toggle() }
        function open(): void { root.show() }
        function close(): void { root.hide() }
        function page(name: string): void { root.page = name; root.show() }
    }

    Process { id: hostProc; command: ["sh","-c","hostnamectl hostname 2>/dev/null || hostname"]; stdout: StdioCollector { onStreamFinished: root.hostname = text.trim() } }
    Process { id: osProc; command: ["sh","-c",". /etc/os-release 2>/dev/null; echo ${PRETTY_NAME:-Linux}"]; stdout: StdioCollector { onStreamFinished: root.osName = text.trim() } }
    Process {
        id: bGet
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | awk -F, '{gsub(/%/,\"\",$4); print $4}'"]
        stdout: StdioCollector { onStreamFinished: { const v = parseInt(text.trim()); if (!isNaN(v)) root.brightness = v / 100; } }
    }
    Process { id: bSet }
    Timer { id: bThrottle; interval: 40; onTriggered: { bSet.command = ["brightnessctl","set",Math.max(1,Math.round(root.brightness*100))+"%"]; bSet.running = true; } }

    Process {
        id: wifiStatus
        command: ["sh", "-c", "nmcli -t -f WIFI g 2>/dev/null; echo '---'; nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | awk -F: '$1==\"yes\"{print $2; exit}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\n---\n");
                root.wifiOn = (parts[0] || "").trim() === "enabled";
                root.currentWifi = (parts[1] || "").trim();
            }
        }
    }
    Process {
        id: wifiScan
        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan yes 2>/dev/null | head -15"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}; const out = [];
                for (const line of text.split("\n")) {
                    if (!line.trim()) continue;
                    const parts = line.split(":");
                    const inUse = parts[0] === "*";
                    const security = parts.length > 3 ? parts[parts.length - 1] : "";
                    const signal = parts.length > 3 ? parts[parts.length - 2] : "0";
                    const ssid = parts.slice(1, parts.length - 2).join(":").replace(/\\:/g, ":").trim();
                    if (!ssid || seen[ssid]) continue;
                    seen[ssid] = true;
                    out.push({ ssid, signal: parseInt(signal) || 0, security: security || "--", inUse });
                }
                out.sort((a,b) => (b.inUse?1:0)-(a.inUse?1:0) || b.signal-a.signal);
                root.wifiNetworks = out; root.wifiScanning = false;
            }
        }
        onExited: root.wifiScanning = false
    }
    Process {
        id: btStatus
        command: ["sh","-c","bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo on || echo off"]
        stdout: StdioCollector { onStreamFinished: root.btOn = text.trim() === "on" }
    }
    Process {
        id: btScan
        command: ["sh", "-c", "bluetoothctl devices 2>/dev/null | head -15; echo '---'; bluetoothctl devices Connected 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const sections = text.split("\n---\n");
                const connected = {};
                for (const l of (sections[1] || "").split("\n")) { const m = l.match(/^Device\s+(\S+)/); if (m) connected[m[1]] = true; }
                const out = [];
                for (const l of (sections[0] || "").split("\n")) { const m = l.match(/^Device\s+(\S+)\s+(.*)$/); if (!m) continue; out.push({ mac:m[1], name:m[2]||m[1], connected:!!connected[m[1]] }); }
                out.sort((a,b) => (b.connected?1:0)-(a.connected?1:0));
                root.btDevices = out; root.btScanning = false;
            }
        }
        onExited: root.btScanning = false
    }

    function refreshWifi() { root.wifiScanning = true; wifiStatus.running = true; wifiScan.running = true; }
    function refreshBt() { root.btScanning = true; btStatus.running = true; btScan.running = true; }

    Component.onCompleted: { hostProc.running = true; osProc.running = true; bGet.running = true; refreshWifi(); refreshBt(); loadWallpapers(); schemeProc.running = true; wallCurProc.running = true; }

    property string wallpaperPath: ""
    property var wallpapers: []
    property string colorScheme: "blue"
    readonly property var schemes: [
        { id:"blue",  name:"Blue",  acc:"#8EA8FF" },
        { id:"peach", name:"Peach", acc:"#FFB59C" },
        { id:"sage",  name:"Sage",  acc:"#A8D5A2" },
        { id:"lilac", name:"Lilac", acc:"#C9A7FF" }
    ]

    function loadWallpapers() { wallProc.running = true; }
    function setWallpaper(path) {
        root.wallpaperPath = path;
        root.sh(["sh","-c","if command -v swww >/dev/null; then swww img " + JSON.stringify(path) + " --transition-type grow --transition-pos 0.9,0.9 --transition-duration 1; elif command -v hyprctl >/dev/null; then hyprctl hyprpaper preload " + JSON.stringify(path) + "; hyprctl hyprpaper wallpaper ', " + JSON.stringify(path) + "'; fi"]);
        root.sh(["sh","-c","mkdir -p ~/.config/souwede && printf %s " + JSON.stringify(path) + " > ~/.config/souwede/wallpaper"]);
    }
    function setScheme(id) {
        root.colorScheme = id;
        root.sh(["sh","-c","mkdir -p ~/.config/souwede && printf %s " + JSON.stringify(id) + " > ~/.config/souwede/color-scheme"]);
    }

    Process {
        id: wallProc
        command: ["sh","-c","find /home/souwede/Documents/souwede-pixel-ui/wallpapers ~/Pictures ~/Wallpapers ~/wallpapers /usr/share/backgrounds -maxdepth 2 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null | head -40"]
        stdout: StdioCollector { onStreamFinished: { root.wallpapers = text.split("\n").map(s=>s.trim()).filter(Boolean); } }
    }
    Process {
        id: schemeProc
        command: ["sh","-c","cat ~/.config/souwede/color-scheme 2>/dev/null || echo blue"]
        stdout: StdioCollector { onStreamFinished: { const v=text.trim(); if(v) root.colorScheme=v; } }
    }
    Process {
        id: wallCurProc
        command: ["sh","-c","cat ~/.config/souwede/wallpaper 2>/dev/null || true"]
        stdout: StdioCollector { onStreamFinished: { root.wallpaperPath = text.trim(); } }
    }

    readonly property var pages: [
        { id:"style", icon:"palette", label:"Style" },
        { id:"wifi", icon:"wifi", label:"Wi-Fi" },
        { id:"bluetooth", icon:"bluetooth", label:"Bluetooth" },
        { id:"sound", icon:"volume_up", label:"Sound" },
        { id:"display", icon:"brightness_6", label:"Display" },
        { id:"about", icon:"info", label:"About" }
    ]

    component Icon: Text {
        property string name: ""
        text: name
        font.family: "Material Symbols Rounded"
        font.pixelSize: 20
        color: "#E4E8F3"
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
    }

    component Toggle: Rectangle {
        id: tog
        property bool on: false
        signal clicked()
        width: 52; height: 30; radius: 15
        color: on ? "#8EA8FF" : Qt.rgba(1,1,1,0.14)
        Behavior on color { ColorAnimation { duration: 160 } }
        Rectangle { width:24; height:24; radius:12; y:3; x: tog.on ? 25 : 3; color:"white"; Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutBack } } }
        MouseArea { anchors.fill: parent; onClicked: tog.clicked() }
    }

    component NavBtn: Rectangle {
        id: nb
        property var pageData: ({})
        property bool active: root.page === (pageData.id || "")
        width: parent ? parent.width : 200
        height: 44; radius: 12
        color: active ? Qt.rgba(142,168,255,0.18) : (ma.containsMouse ? Qt.rgba(1,1,1,0.05) : "transparent")
        Row {
            anchors.fill: parent; anchors.leftMargin: 12; spacing: 10
            Icon { name: nb.pageData.icon || ""; font.pixelSize: 20; color: nb.active ? "#BFD0FF" : "#AAB3C8"; anchors.verticalCenter: parent.verticalCenter }
            Text { text: nb.pageData.label || ""; font.pixelSize: 14; font.weight: nb.active ? Font.DemiBold : Font.Normal; color: nb.active ? "#EDF1FF" : "#C7CEDF"; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: root.page = nb.pageData.id || root.page }
    }

    component SettingCard: Rectangle {
        Layout.fillWidth: true
        default property alias content: col.data
        implicitHeight: col.implicitHeight + 28
        radius: 18
        color: Qt.rgba(1,1,1,0.04)
        border.color: Qt.rgba(1,1,1,0.06)
        ColumnLayout { id: col; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 } spacing: 10 }
    }

    PanelWindow {
        id: win
        visible: root.open
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "souwede-settings"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        anchors { top: true; bottom: true; left: true; right: true }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.05,0.06,0.09,0.45)
            MouseArea { anchors.fill: parent; onClicked: root.hide() }
        }

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 980)
            height: Math.min(parent.height - 80, 680)
            radius: 28
            color: "#151925"
            border.color: Qt.rgba(1,1,1,0.08)
            clip: true
            MouseArea { anchors.fill: parent }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.preferredWidth: 240
                    Layout.fillHeight: true
                    color: Qt.rgba(1,1,1,0.02)
                    border.color: Qt.rgba(1,1,1,0.04)

                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 16; spacing: 8
                        Text { text: "Settings"; font.pixelSize: 28; font.weight: Font.Bold; color: "#EEF2FF"; Layout.bottomMargin: 8 }
                        Repeater { model: root.pages; delegate: NavBtn { required property var modelData; pageData: modelData; Layout.fillWidth: true } }
                        Item { Layout.fillHeight: true }
                        Rectangle {
                            Layout.fillWidth: true; height: 44; radius: 12
                            color: closeMa.containsMouse ? Qt.rgba(1,1,1,0.06) : "transparent"
                            Row { anchors.fill: parent; anchors.leftMargin: 12; spacing: 10; Icon { name: "close"; font.pixelSize: 20; color: "#AAB3C8"; anchors.verticalCenter: parent.verticalCenter } Text { text: "Close"; font.pixelSize: 14; color: "#C7CEDF"; anchors.verticalCenter: parent.verticalCenter } }
                            MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.hide() }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; Layout.fillHeight: true; color: "transparent"
                    Flickable {
                        anchors.fill: parent; anchors.margins: 28
                        contentHeight: pageCol.implicitHeight
                        clip: true; boundsBehavior: Flickable.StopAtBounds
                        ColumnLayout {
                            id: pageCol
                            width: parent.width
                            spacing: 14

                            Text { text: root.pages.find(p=>p.id===root.page)?.label || "Settings"; font.pixelSize: 32; font.weight: Font.Bold; color: "#F3F6FF" }


                            // Style
                            SettingCard { visible: root.page === "style"
                                Text { text: "Color Scheme"; font.pixelSize: 16; font.weight: Font.Medium; color:"#EDF1FF" }
                                Flow { Layout.fillWidth: true; spacing: 10
                                    Repeater { model: root.schemes
                                        delegate: Rectangle {
                                            required property var modelData
                                            width: 110; height: 44; radius: 12
                                            color: root.colorScheme === modelData.id ? Qt.rgba(1,1,1,0.10) : Qt.rgba(1,1,1,0.03)
                                            border.color: root.colorScheme === modelData.id ? modelData.acc : Qt.rgba(1,1,1,0.06)
                                            border.width: root.colorScheme === modelData.id ? 2 : 1
                                            Row { anchors.centerIn: parent; spacing: 8
                                                Rectangle { width: 14; height: 14; radius: 7; color: modelData.acc; anchors.verticalCenter: parent.verticalCenter }
                                                Text { text: modelData.name; color:"#EDF1FF"; font.pixelSize: 13; font.weight: Font.Medium }
                                            }
                                            MouseArea { anchors.fill: parent; onClicked: root.setScheme(modelData.id) }
                                        }
                                    }
                                }
                                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1,1,1,0.06) }
                                RowLayout { Layout.fillWidth: true
                                    Text { text: "Wallpaper"; font.pixelSize: 16; font.weight: Font.Medium; color:"#EDF1FF"; Layout.fillWidth: true }
                                    Rectangle { width:34; height:34; radius:10; color: refWall.containsMouse?Qt.rgba(1,1,1,0.08):"transparent"; Icon { anchors.centerIn: parent; name:"refresh"; font.pixelSize:18; color:"#C7CEDF" } MouseArea { id: refWall; anchors.fill: parent; hoverEnabled: true; onClicked: root.loadWallpapers() } }
                                }
                                Flow { Layout.fillWidth: true; spacing: 10
                                    Repeater { model: root.wallpapers
                                        delegate: Rectangle {
                                            required property var modelData
                                            width: 150; height: 90; radius: 14
                                            color: Qt.rgba(1,1,1,0.04)
                                            border.color: root.wallpaperPath === modelData ? "#8EA8FF" : Qt.rgba(1,1,1,0.08)
                                            border.width: root.wallpaperPath === modelData ? 2 : 1
                                            clip: true
                                            Image { anchors.fill: parent; anchors.margins: 2; source: "file://" + modelData; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: true }
                                            Rectangle { anchors.fill: parent; color: wPick.containsMouse ? Qt.rgba(1,1,1,0.08) : "transparent" }
                                            MouseArea { id: wPick; anchors.fill: parent; hoverEnabled: true; onClicked: root.setWallpaper(modelData) }
                                        }
                                    }
                                }
                                Text { visible: root.wallpapers.length === 0; text: "No wallpapers found in ~/Pictures, ~/Wallpapers, or /usr/share/backgrounds"; color:"#98A2B8"; font.pixelSize:12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                            }
                            // Wi-Fi
                            SettingCard { visible: root.page === "wifi"
                                RowLayout { Layout.fillWidth: true
                                    Column { Layout.fillWidth: true; spacing: 2; Text { text: "Wi-Fi"; font.pixelSize: 16; font.weight: Font.Medium; color: "#EDF1FF" } Text { text: root.wifiOn ? (root.currentWifi ? "Connected to " + root.currentWifi : "On") : "Off"; font.pixelSize: 12; color: "#98A2B8" } }
                                    Toggle { on: root.wifiOn; onClicked: { root.wifiOn = !root.wifiOn; root.sh(["nmcli","radio","wifi",root.wifiOn?"on":"off"]); if(root.wifiOn) root.refreshWifi(); } }
                                }
                                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1,1,1,0.06) }
                                RowLayout { Layout.fillWidth: true; Text { text: root.wifiScanning ? "Scanning..." : "Networks"; font.pixelSize: 13; color: "#AAB3C8" } Item { Layout.fillWidth: true } Rectangle { width:34; height:34; radius:10; color: refW.containsMouse?Qt.rgba(1,1,1,0.08):"transparent"; Icon { anchors.centerIn: parent; name:"refresh"; font.pixelSize:18; color:"#C7CEDF" } MouseArea { id: refW; anchors.fill: parent; hoverEnabled: true; onClicked: root.refreshWifi() } } }
                                Repeater {
                                    model: root.wifiNetworks
                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true; height: 52; radius: 14
                                        color: wma.containsMouse ? Qt.rgba(1,1,1,0.06) : (modelData.inUse ? Qt.rgba(142,168,255,0.14) : Qt.rgba(1,1,1,0.02))
                                        RowLayout { anchors.fill: parent; anchors.margins: 12; spacing: 10
                                            Icon { name: modelData.signal > 66 ? "signal_wifi_4_bar" : modelData.signal > 33 ? "network_wifi_3_bar" : "network_wifi_1_bar"; color: modelData.inUse ? "#AFC0FF" : "#C7CEDF" }
                                            Column { Layout.fillWidth: true; Text { text: modelData.ssid; color:"#EDF1FF"; font.pixelSize:13; font.weight: modelData.inUse?Font.DemiBold:Font.Normal; elide: Text.ElideRight } Text { text: modelData.inUse ? "Connected" : (modelData.security && modelData.security !== "--" ? "Secured" : "Open"); color:"#98A2B8"; font.pixelSize:11 } }
                                            Text { text: modelData.signal + "%"; color:"#98A2B8"; font.pixelSize:11 }
                                        }
                                        MouseArea { id: wma; anchors.fill: parent; hoverEnabled: true; onClicked: { if(modelData.inUse) return; root.sh(["nmcli","dev","wifi","connect",modelData.ssid]); root.currentWifi = modelData.ssid; } }
                                    }
                                }
                            }

                            // Bluetooth
                            SettingCard { visible: root.page === "bluetooth"
                                RowLayout { Layout.fillWidth: true
                                    Column { Layout.fillWidth: true; spacing: 2; Text { text: "Bluetooth"; font.pixelSize: 16; font.weight: Font.Medium; color: "#EDF1FF" } Text { text: root.btOn ? "On" : "Off"; font.pixelSize: 12; color: "#98A2B8" } }
                                    Toggle { on: root.btOn; onClicked: { root.btOn = !root.btOn; root.sh(["bluetoothctl","power",root.btOn?"on":"off"]); if(root.btOn) root.refreshBt(); } }
                                }
                                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1,1,1,0.06) }
                                RowLayout { Layout.fillWidth: true; Text { text: root.btScanning ? "Scanning..." : "Devices"; font.pixelSize: 13; color: "#AAB3C8" } Item { Layout.fillWidth: true } Rectangle { width:34; height:34; radius:10; color: refB.containsMouse?Qt.rgba(1,1,1,0.08):"transparent"; Icon { anchors.centerIn: parent; name:"refresh"; font.pixelSize:18; color:"#C7CEDF" } MouseArea { id: refB; anchors.fill: parent; hoverEnabled: true; onClicked: root.refreshBt() } } }
                                Repeater {
                                    model: root.btDevices
                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true; height: 52; radius: 14
                                        color: bma.containsMouse ? Qt.rgba(1,1,1,0.06) : (modelData.connected ? Qt.rgba(142,168,255,0.14) : Qt.rgba(1,1,1,0.02))
                                        RowLayout { anchors.fill: parent; anchors.margins: 12; spacing: 10
                                            Icon { name: modelData.connected ? "bluetooth_connected" : "bluetooth"; color: modelData.connected ? "#AFC0FF" : "#C7CEDF" }
                                            Column { Layout.fillWidth: true; Text { text: modelData.name; color:"#EDF1FF"; font.pixelSize:13; font.weight: modelData.connected?Font.DemiBold:Font.Normal; elide: Text.ElideRight } Text { text: modelData.connected ? "Connected" : modelData.mac; color:"#98A2B8"; font.pixelSize:11 } }
                                        }
                                        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; onClicked: { root.sh(["bluetoothctl", modelData.connected?"disconnect":"connect", modelData.mac]); root.refreshBt(); } }
                                    }
                                }
                            }

                            // Sound
                            SettingCard { visible: root.page === "sound"
                                Text { text: "Output Volume"; font.pixelSize: 16; font.weight: Font.Medium; color:"#EDF1FF" }
                                RowLayout { Layout.fillWidth: true; spacing: 12
                                    Icon { name: root.muted ? "volume_off" : "volume_up"; color:"#C7CEDF" }
                                    Slider {
                                        Layout.fillWidth: true; from:0; to:1; value: root.volume
                                        onMoved: { if (Pipewire.defaultAudioSink?.audio) { Pipewire.defaultAudioSink.audio.volume = value; Pipewire.defaultAudioSink.audio.muted = false; } }
                                    }
                                    Text { text: Math.round(root.volume*100) + "%"; color:"#98A2B8"; font.pixelSize:12; Layout.preferredWidth: 42 }
                                }
                                RowLayout { Layout.fillWidth: true
                                    Text { text: "Mute"; font.pixelSize: 14; color:"#C7CEDF"; Layout.fillWidth: true }
                                    Toggle { on: root.muted; onClicked: { if (Pipewire.defaultAudioSink?.audio) Pipewire.defaultAudioSink.audio.muted = !Pipewire.defaultAudioSink.audio.muted; } }
                                }
                            }

                            // Display
                            SettingCard { visible: root.page === "display"
                                Text { text: "Brightness"; font.pixelSize: 16; font.weight: Font.Medium; color:"#EDF1FF" }
                                RowLayout { Layout.fillWidth: true; spacing: 12
                                    Icon { name: "brightness_6"; color:"#C7CEDF" }
                                    Slider { Layout.fillWidth: true; from:0.05; to:1; value: root.brightness; onMoved: { root.brightness = value; bThrottle.restart(); } }
                                    Text { text: Math.round(root.brightness*100) + "%"; color:"#98A2B8"; font.pixelSize:12; Layout.preferredWidth: 42 }
                                }
                            }

                            // About
                            SettingCard { visible: root.page === "about"
                                Text { text: "Souwede OS"; font.pixelSize: 24; font.weight: Font.Bold; color:"#F3F6FF" }
                                Text { text: root.osName; font.pixelSize: 14; color:"#AAB3C8" }
                                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1,1,1,0.06) }
                                Text { text: "Device: " + root.hostname; font.pixelSize: 13; color:"#C7CEDF" }
                                Text { text: "Shell: Souwede (Hyprland + Quickshell)"; font.pixelSize: 13; color:"#C7CEDF" }
                                Text { text: "Session: Separate from Ubuntu/GNOME"; font.pixelSize: 13; color:"#C7CEDF" }
                            }
                        }
                    }
                }
            }
        }
    }
}
