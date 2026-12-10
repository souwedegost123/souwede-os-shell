//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QML2_IMPORT_PATH=/home/souwede/.local/lib/qt6/qml
//@ pragma DefaultEnv QS_DROP_EXPENSIVE_FONTS=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
//@ pragma DefaultEnv QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services
import qs.modules.drawers
import qs.daemons

ShellRoot {
    id: root
    settings.watchFiles: true

    Component.onCompleted: {
        Notifs;
        Players;
        Brightness;
        Weather.reload();
        if (GlobalConfig.utilities.vpn.enabled)
            VPN;
    }

    FontLoader {
        source: Quickshell.shellPath("assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
    }

    Binding {
        target: ShellState
        property: "shellRoot"
        value: root
    }

    Drawers {}
    Shortcuts {}
    BatteryMonitor {}
    GameMode {}
    IdleInhibit {}
}
