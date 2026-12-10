pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import qs.components
import qs.services
import qs.utils

Item {
    id: root

    required property string appId
    required property var desktopEntry
    required property var toplevels
    required property bool active
    required property bool pinned
    required property int dockIndex
    required property real iconSize
    required property real iconScale
    property bool globalMenuOpen: false
    property string customIcon: ""
    property string labelOverride: ""
    signal menuStateChanged(bool open)
    signal pinToggled(string id, string name, bool currentlyPinned)
    signal reorderRequested(string id, int toIndex)
    signal pointerXChanged(real x)
    signal clickedOverride()

    readonly property bool hasOverride: customIcon !== "" || labelOverride !== ""
    readonly property bool running: toplevels.length > 0
    readonly property string label: labelOverride !== "" ? labelOverride : (desktopEntry?.name ?? appId)
    readonly property string iconSource: {
        if (customIcon !== "") return customIcon;
        const de = root.desktopEntry ?? DesktopEntries.heuristicLookup(root.appId);
        const icon = de?.icon ?? "";
        return icon ? Quickshell.iconPath(icon, "application-x-executable") : Quickshell.iconPath("application-x-executable");
    }

    property bool menuOpen: false
    onGlobalMenuOpenChanged: if (!globalMenuOpen && menuOpen) menuOpen = false
    function closeMenu(): void { if (menuOpen) { menuOpen = false; menuStateChanged(false); } }

    implicitWidth: Math.max(58, iconBox.width + 10)
    implicitHeight: root.iconSize * root.iconScale + 18
    z: dragProxy.visible ? 200 : (menuOpen ? 150 : 0)

    // bounce on launch/click
    SequentialAnimation {
        id: bounce
        NumberAnimation { target: iconBox; property: "anchors.bottomMargin"; to: 18; duration: 120; easing.type: Easing.OutQuad }
        NumberAnimation { target: iconBox; property: "anchors.bottomMargin"; to: 6; duration: 180; easing.type: Easing.OutBounce }
    }

    Item {
        id: iconBox
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: indicator.top
        anchors.bottomMargin: 6
        width: root.iconSize
        height: root.iconSize
        scale: root.iconScale
        transformOrigin: Item.Bottom
        opacity: dragProxy.visible ? 0.3 : 1
        Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }

        IconImage { anchors.fill: parent; source: root.iconSource; asynchronous: true }
    }

    Rectangle {
        id: indicator
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        implicitWidth: root.active ? 18 : (root.running ? 5 : 0)
        implicitHeight: 4
        radius: 2
        color: root.active ? Colours.palette.m3primary : Qt.alpha(Colours.palette.m3onSurface, 0.75)
        opacity: root.running || root.active ? 1 : 0
        Behavior on implicitWidth { Anim { duration: Tokens.anim.durations.small } }
        Behavior on opacity { Anim { duration: Tokens.anim.durations.small } }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        drag.target: root.pinned && !root.hasOverride ? dragProxy : null
        drag.axis: Drag.XAxis
        drag.threshold: 10

        onPositionChanged: mouse => root.pointerXChanged(root.x + mouse.x)
        onEntered: root.pointerXChanged(root.x + root.width / 2)
        onExited: root.pointerXChanged(-10000)
        onPressed: event => {
            if (event.button === Qt.RightButton && !root.hasOverride) {
                root.menuOpen = !root.menuOpen;
                root.menuStateChanged(root.menuOpen);
            }
        }
        onReleased: {
            if (dragProxy.visible) {
                const delta = Math.round(dragProxy.x / 64);
                dragProxy.x = 0; dragProxy.visible = false;
                if (delta !== 0) root.reorderRequested(root.appId, root.dockIndex + delta);
            }
        }
        onClicked: event => {
            if (event.button === Qt.RightButton) return;
            root.closeMenu();
            if (root.hasOverride && event.button === Qt.LeftButton) { bounce.restart(); root.clickedOverride(); return; }
            if (event.button === Qt.MiddleButton) { if (root.desktopEntry) root.desktopEntry.execute(); return; }
            bounce.restart();
            if (root.toplevels.length > 0) {
                const t = root.toplevels[0];
                const addr = t.address ?? "";
                if (addr) Hypr.dispatch(`focuswindow address:0x${addr}`);
                else t.activate();
            } else if (root.desktopEntry) {
                root.desktopEntry.execute();
            }
        }
        drag.onActiveChanged: {
            if (drag.active && root.pinned && !root.hasOverride) { root.closeMenu(); dragProxy.visible = true; }
            else if (!drag.active) { dragProxy.visible = false; dragProxy.x = 0; }
        }
    }

    Item {
        id: dragProxy
        visible: false
        width: root.width; height: root.height; x: 0; z: 300
        IconImage { anchors.horizontalCenter: parent.horizontalCenter; y: 4; implicitSize: root.iconSize; source: root.iconSource; asynchronous: true }
    }

    // Tooltip
    StyledRect {
        visible: mouseArea.containsMouse && !root.menuOpen
        anchors.bottom: parent.top; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottomMargin: 10
        implicitWidth: tip.implicitWidth + Tokens.padding.medium * 2
        implicitHeight: tip.implicitHeight + Tokens.padding.small * 2
        radius: Tokens.rounding.small
        color: Qt.alpha(Colours.tPalette.m3surfaceContainerHigh, 0.96)
        border.width: 1; border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.3)
        z: 500
        StyledText { id: tip; anchors.centerIn: parent; text: root.label; font: Tokens.font.body.small; color: Colours.palette.m3onSurface }
    }

    // Context menu
    Item {
        visible: menuBg.opacity > 0.01
        anchors.bottom: parent.top; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottomMargin: 10
        width: menuBg.implicitWidth; height: menuBg.implicitHeight; z: 400

        StyledRect {
            id: menuBg
            opacity: root.menuOpen ? 1 : 0
            scale: root.menuOpen ? 1 : 0.95
            transformOrigin: Item.Bottom
            implicitWidth: menuCol.implicitWidth + Tokens.padding.medium * 2
            implicitHeight: menuCol.implicitHeight + Tokens.padding.small * 2
            radius: Tokens.rounding.large
            color: Qt.alpha(Colours.tPalette.m3surfaceContainerHigh, 0.97)
            border.width: 1; border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.35)
            Behavior on opacity { Anim { duration: Tokens.anim.durations.small } }
            Behavior on scale { Anim { duration: Tokens.anim.durations.small } }

            Column {
                id: menuCol; anchors.centerIn: parent; spacing: 2
                DockMenuItem { text: root.pinned ? "Unpin from dock" : "Pin to dock"; onClicked: { root.pinToggled(root.desktopEntry?.id ?? root.appId, root.label, root.pinned); root.closeMenu(); } }
                DockMenuItem { text: "New window"; visible: !!root.desktopEntry; onClicked: { root.desktopEntry?.execute(); root.closeMenu(); } }
                DockMenuItem { text: "Close"; visible: root.running; onClicked: { for (const t of root.toplevels) { const a = t.address ?? ""; if (a) Hypr.dispatch(`closewindow address:0x${a}`); } root.closeMenu(); } }
            }
        }
    }

    component DockMenuItem: StyledRect {
        id: mi
        required property string text
        signal clicked()
        implicitWidth: Math.max(170, miLabel.implicitWidth + Tokens.padding.medium * 2)
        implicitHeight: miLabel.implicitHeight + Tokens.padding.small * 2 + 4
        radius: Tokens.rounding.small
        color: miHover.containsMouse ? Colours.tPalette.m3surfaceContainerHighest : "transparent"
        StyledText { id: miLabel; anchors.centerIn: parent; text: mi.text; font: Tokens.font.body.small; color: Colours.palette.m3onSurface }
        StateLayer { id: miHover; radius: mi.radius; function onClicked(): void { mi.clicked(); } }
    }
}
