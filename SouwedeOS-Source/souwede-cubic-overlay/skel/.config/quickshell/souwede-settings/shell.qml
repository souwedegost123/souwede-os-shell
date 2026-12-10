//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QML2_IMPORT_PATH=/home/souwede/.local/lib/qt6/qml
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.modules.nexus

ShellRoot {
    id: root
    settings.watchFiles: true

    property bool open: true

    Component.onCompleted: {
        Notifs;
        Players;
        Brightness;
        Weather.reload();
    }

    FontLoader {
        source: Quickshell.shellPath("assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
    }

    IpcHandler {
        target: "settings"
        function toggle(): void { root.open = !root.open; if (root.open) winLoader.active = true; }
        function open(): void { root.open = true; winLoader.active = true; }
        function close(): void { root.open = false; }
    }

    LazyLoader {
        id: winLoader
        active: root.open

        FloatingWindow {
            id: win
            visible: root.open
            color: "#161926"
            surfaceFormat.opaque: false
            title: "Souwede Settings"
            implicitWidth: nexus.implicitWidth
            implicitHeight: nexus.implicitHeight
            minimumSize.width: 900
            minimumSize.height: 600
            onVisibleChanged: if (!visible) root.open = false

            Nexus {
                id: nexus
                anchors.fill: parent
                nState.screen: win.screen
                nState.isWindow: true
                onClose: root.open = false
            }

            Behavior on color { CAnim {} }
        }
    }
}
