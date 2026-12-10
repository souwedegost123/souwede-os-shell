pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.services
import qs.utils

Item {
    id: root

    required property var popouts

    readonly property var apps: {
        const byClass = new Map();
        const active = (Hypr.activeToplevel?.lastIpcObject?.class ?? "").toLowerCase();
        const toplevels = Hypr.toplevels?.values ?? [];
        for (const t of toplevels) {
            const cls = t?.lastIpcObject?.class ?? "";
            const key = cls.toLowerCase();
            if (!key) continue;
            if (!byClass.has(key)) byClass.set(key, { cls, key, count: 0, active: false });
            const e = byClass.get(key);
            e.count++;
            if (key === active) e.active = true;
        }
        return Array.from(byClass.values()).slice(0, 6);
    }

    visible: apps.length > 0
    implicitWidth: 46
    implicitHeight: bg.implicitHeight

    StyledRect {
        id: bg
        anchors.horizontalCenter: parent.horizontalCenter
        width: 46
        implicitHeight: col.implicitHeight + 14
        radius: 23
        color: Colours.tPalette.m3surfaceContainer
        border.width: 1
        border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.25)

        ColumnLayout {
            id: col
            anchors.centerIn: parent
            spacing: 6

            Repeater {
                model: root.apps
                delegate: Item {
                    id: appItem
                    required property var modelData
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 32
                    implicitHeight: 32

                    readonly property string cls: appItem.modelData.cls
                    readonly property string lower: cls.toLowerCase()
                    readonly property string entryIcon: DesktopEntries.heuristicLookup(cls)?.icon ?? ""
                    readonly property string base: "/home/souwede/.local/share/icons/Fluent-Souwede-Blue/scalable/apps/"
                    property int iconIdx: 0
                    readonly property var candidates: {
                        const c = [];
                        const add = v => { if (v && !c.includes(v)) c.push(v); };
                        add(entryIcon); add(lower); add(cls);
                        add(lower.replace(/\s+/g, "-")); add(lower.replace(/\s+/g, ""));
                        if (lower.includes("firefox")) add("firefox");
                        if (lower.includes("code") || lower.includes("codium")) add("visual-studio-code");
                        if (lower.includes("terminal") || lower.includes("kitty") || lower.includes("foot")) add("utilities-terminal");
                        return c.map(n => "file://" + base + n + ".svg");
                    }

                    StyledRect {
                        anchors.fill: parent
                        radius: 10
                        color: appItem.modelData.active ? Colours.palette.m3secondaryContainer : hover.hovered ? Qt.alpha(Colours.palette.m3onSurface, 0.08) : "transparent"
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }

                    Image {
                        id: icon
                        anchors.centerIn: parent
                        width: 22; height: 22
                        asynchronous: true
                        mipmap: true
                        fillMode: Image.PreserveAspectFit
                        source: appItem.iconIdx < appItem.candidates.length ? appItem.candidates[appItem.iconIdx] : ""
                        visible: status === Image.Ready
                        onStatusChanged: { if (status === Image.Error && appItem.iconIdx < appItem.candidates.length - 1) appItem.iconIdx++; }
                    }
                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: 22
                        asynchronous: true
                        mipmap: true
                        source: Icons.getAppIcon(appItem.cls, "application-x-executable")
                        visible: !icon.visible
                    }

                    Rectangle {
                        visible: appItem.modelData.active
                        width: 3; height: 14; radius: 1.5
                        color: Colours.palette.m3primary
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: -2
                    }

                    StyledRect {
                        visible: appItem.modelData.count > 1
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.rightMargin: -1
                        anchors.bottomMargin: -1
                        width: 14; height: 14; radius: 7
                        color: Colours.palette.m3tertiaryContainer
                        StyledText {
                            anchors.centerIn: parent
                            text: appItem.modelData.count.toString()
                            font.pixelSize: 8
                            font.weight: Font.Bold
                            color: Colours.palette.m3onTertiaryContainer
                        }
                    }

                    HoverHandler { id: hover }
                    TapHandler {
                        onTapped: {
                            const ws = Hypr.toplevels.values.find(t => (t?.lastIpcObject?.class ?? "").toLowerCase() === appItem.lower);
                            if (ws?.address)
                                Hypr.dispatch(`focuswindow address:${ws.address}`);
                        }
                    }
                }
            }
        }
    }
}
