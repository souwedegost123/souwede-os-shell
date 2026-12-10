pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils

Scope {
    id: root

    readonly property var runningApps: {
        const map = new Map();
        for (const t of (Hypr.toplevels.values ?? [])) {
            const ipc = t.lastIpcObject;
            if (!ipc || !ipc.mapped || !ipc.class) continue;
            const id = appIdFor(ipc.class, ipc.title);
            if (!map.has(id)) map.set(id, { appId: id, desktop: desktopFor(id, ipc.class), toplevels: [t], active: !!t.activated });
            else { const e = map.get(id); e.toplevels.push(t); e.active = e.active || !!t.activated; }
        }
        return map;
    }

    readonly property var dockItems: {
        const pinned = []; const running = []; const seen = new Set();
        for (const id of DockState.pinnedApps) {
            const de = desktopFor(id, id);
            const run = runningApps.get(id) ?? (de ? runningByDesktop(de) : null);
            if (!de && (!run || !run.toplevels.length)) continue;
            pinned.push({ appId: de?.id ?? id, desktop: de, toplevels: run?.toplevels ?? [], active: run?.active ?? false, pinned: true });
            seen.add(id); if (de) seen.add(de.id);
        }
        for (const [id, run] of runningApps) {
            if (seen.has(id) || (run.desktop && seen.has(run.desktop.id))) continue;
            running.push({ appId: id, desktop: run.desktop, toplevels: run.toplevels, active: run.active, pinned: false });
        }
        return { pinned, running, all: pinned.concat(running) };
    }

    function appIdFor(cls: string, title: string): string {
        const de = DesktopEntries.heuristicLookup(cls) ?? DesktopEntries.heuristicLookup(title);
        return de?.id ?? cls.toLowerCase();
    }
    function desktopFor(id: string, cls: string): var {
        return DesktopEntries.heuristicLookup(cls) ?? DesktopEntries.heuristicLookup(id)
            ?? DesktopEntries.applications.values.find(a => a.id === id || a.id.toLowerCase() === String(id).toLowerCase()) ?? null;
    }
    function runningByDesktop(de: var): var {
        if (!de) return null;
        for (const [id, run] of runningApps)
            if (id === de.id || run.desktop?.id === de.id) return run;
        return null;
    }

    Variants {
        model: Screens.screens

        PanelWindow {
            id: win
            required property ShellScreen modelData

            readonly property var monitor: Hypr.monitorFor(modelData)
            readonly property bool fullscreen: monitor?.activeWorkspace?.toplevels.values.some(t => (t.lastIpcObject.fullscreen ?? 0) > 0) ?? false
            readonly property bool taskbarMode: fullscreen
            readonly property int iconSize: taskbarMode ? 38 : 52
            readonly property real magnification: taskbarMode ? 1 : 1.55
            readonly property real magnificationRadius: 120
            property bool menuOpen: false
            property real pointerX: -10000
            readonly property bool reveal: taskbarMode || DockState.pinned || hoverArea.containsMouse || menuOpen

            screen: modelData
            color: "transparent"
            WlrLayershell.namespace: "caelestia-dock"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            exclusiveZone: (taskbarMode || DockState.pinned) ? Math.round(dockInner.implicitHeight + 10) : 0

            anchors.bottom: true; anchors.left: true; anchors.right: true
            implicitHeight: taskbarMode ? dockInner.implicitHeight + 10 : (menuOpen ? 320 : 150)
            mask: Region { item: inputArea }

            Item {
                id: inputArea
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: taskbarMode ? win.width : Math.max(260, dockInner.implicitWidth + 60)
                height: taskbarMode ? win.implicitHeight : (win.reveal ? win.implicitHeight : 6)
            }

            MouseArea { anchors.fill: parent; z: 1; enabled: win.menuOpen; acceptedButtons: Qt.AllButtons; onPressed: win.menuOpen = false }

            MouseArea {
                id: hoverArea
                anchors.fill: inputArea
                z: 2
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onExited: win.pointerX = -10000
                onPositionChanged: mouse => win.pointerX = mouse.x

                Item {
                    id: dockInner
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: win.reveal ? 8 : -(height + 20)
                    anchors.horizontalCenter: win.taskbarMode ? undefined : parent.horizontalCenter
                    anchors.left: win.taskbarMode ? parent.left : undefined
                    anchors.right: win.taskbarMode ? parent.right : undefined
                    width: win.taskbarMode ? win.width : implicitWidth
                    implicitWidth: win.taskbarMode ? win.width : (dockRow.implicitWidth + Tokens.padding.extraLarge * 2)
                    implicitHeight: win.iconSize + 34

                    Behavior on anchors.bottomMargin {
                        NumberAnimation { duration: Tokens.anim.durations.normal; easing.type: Easing.OutCubic }
                    }

                    // Shelf
                    StyledRect {
                        anchors.fill: parent
                        radius: win.taskbarMode ? 0 : 28
                        color: Colours.tPalette.m3surfaceContainer
                        opacity: win.taskbarMode ? 0.98 : 0.82
                    }
                    StyledRect {
                        anchors.fill: parent
                        radius: win.taskbarMode ? 0 : 28
                        color: "transparent"
                        border.width: win.taskbarMode ? 0 : 1
                        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.28)
                    }
                    // subtle top highlight for glass feel
                    Rectangle {
                        visible: !win.taskbarMode
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: 1; height: parent.radius
                        radius: parent.radius - 1
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.alpha(Colours.palette.m3onSurface, 0.08) }
                            GradientStop { position: 1.0; color: "transparent" }
                        }
                    }

                    RowLayout {
                        id: dockRow
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        anchors.horizontalCenter: win.taskbarMode ? undefined : parent.horizontalCenter
                        anchors.left: win.taskbarMode ? parent.left : undefined
                        anchors.right: win.taskbarMode ? parent.right : undefined
                        anchors.leftMargin: win.taskbarMode ? Tokens.padding.medium : 0
                        anchors.rightMargin: win.taskbarMode ? Tokens.padding.medium : 0
                        spacing: win.taskbarMode ? 4 : 2

                        // Launcher
                        DockAppButton {
                            appId: "__launcher__"
                            desktopEntry: null
                            toplevels: []
                            active: false
                            pinned: true
                            dockIndex: -1
                            iconSize: win.iconSize
                            iconScale: iconScaleFor(this)
                            customIcon: SysInfo.osLogo
                            labelOverride: Tr.tr("Applications")
                            onClickedOverride: { const s = ShellState.forScreen(win.modelData); if (s) s.launcher = !s.launcher; }
                            onPointerXChanged: x => win.pointerX = mapToItem(hoverArea, mapFromItem(this, x, 0).x, 0).x
                        }

                        DockSeparator {}

                        Repeater {
                            model: root.dockItems.pinned
                            delegate: DockAppButton {
                                required property var modelData
                                required property int index
                                appId: modelData.appId
                                desktopEntry: modelData.desktop
                                toplevels: modelData.toplevels
                                active: modelData.active
                                pinned: modelData.pinned
                                dockIndex: index
                                iconSize: win.iconSize
                                iconScale: iconScaleFor(this)
                                globalMenuOpen: win.menuOpen
                                onMenuStateChanged: open => win.menuOpen = open
                                onPointerXChanged: x => win.pointerX = mapToItem(hoverArea, mapFromItem(this, x, 0).x, 0).x
                                onPinToggled: (id, name, pinnedNow) => { DockState.togglePin(id); notifyPin(name, pinnedNow); }
                                onReorderRequested: (id, toIdx) => { if (modelData.pinned) DockState.move(id, Math.max(0, Math.min(toIdx, DockState.pinnedApps.length - 1))); }
                            }
                        }

                        DockSeparator { visible: root.dockItems.running.length > 0 }

                        Repeater {
                            model: root.dockItems.running
                            delegate: DockAppButton {
                                required property var modelData
                                required property int index
                                appId: modelData.appId
                                desktopEntry: modelData.desktop
                                toplevels: modelData.toplevels
                                active: modelData.active
                                pinned: modelData.pinned
                                dockIndex: DockState.pinnedApps.length + index
                                iconSize: win.iconSize
                                iconScale: iconScaleFor(this)
                                globalMenuOpen: win.menuOpen
                                onMenuStateChanged: open => win.menuOpen = open
                                onPointerXChanged: x => win.pointerX = mapToItem(hoverArea, mapFromItem(this, x, 0).x, 0).x
                                onPinToggled: (id, name, pinnedNow) => { DockState.togglePin(id); notifyPin(name, pinnedNow); }
                                onReorderRequested: (id, toIdx) => {}
                            }
                        }

                        Item { Layout.fillWidth: true; visible: win.taskbarMode }
                        StyledText { visible: win.taskbarMode; Layout.alignment: Qt.AlignVCenter; text: Time.format("ddd MMM d  hh:mm"); font: Tokens.font.body.small; color: Colours.palette.m3onSurfaceVariant }
                    }
                }
            }

            function iconScaleFor(item): real {
                if (win.taskbarMode || win.pointerX < -1000) return 1;
                const p = item.mapToItem(hoverArea, item.width / 2, 0);
                const dist = Math.abs(win.pointerX - p.x);
                return 1 + (win.magnification - 1) * Math.exp(-(dist * dist) / (win.magnificationRadius * win.magnificationRadius));
            }

            function notifyPin(name: string, wasPinned: bool): void {
                const msg = wasPinned ? Tr.tr("Unpinned from dock") : Tr.tr("Pinned to dock");
                try { Toaster.toast(msg, name, wasPinned ? "keep_off" : "keep"); }
                catch (e) { Quickshell.execDetached(["notify-send", "-a", "Souwede OS", msg, name]); }
            }

            component DockSeparator: StyledRect {
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: 4; Layout.rightMargin: 4
                implicitWidth: 1
                implicitHeight: win.iconSize * 0.65
                radius: 1
                color: Qt.alpha(Colours.palette.m3outlineVariant, 0.45)
                visible: !win.taskbarMode
            }
        }
    }
}
