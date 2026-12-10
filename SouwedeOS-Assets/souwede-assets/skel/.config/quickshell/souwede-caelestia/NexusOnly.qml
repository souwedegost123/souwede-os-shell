import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.modules.nexus

Scope {
    id: root

    FloatingWindow {
        id: win
        visible: true
        color: Colours.tPalette.m3surface
        surfaceFormat.opaque: false
        implicitWidth: nexus.implicitWidth
        implicitHeight: nexus.implicitHeight
        minimumSize.width: contentItem.Tokens.sizes.nexus.minWidth
        minimumSize.height: contentItem.Tokens.sizes.nexus.minHeight
        title: Tr.tr("Settings")

        Nexus {
            id: nexus
            anchors.fill: parent
            nState.screen: win.screen
            nState.isWindow: true
            onClose: Qt.quit()
        }

        onVisibleChanged: {
            if (!visible)
                Qt.quit();
        }
    }
}
