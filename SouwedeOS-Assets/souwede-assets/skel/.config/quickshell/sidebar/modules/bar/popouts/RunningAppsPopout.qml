pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

ColumnLayout {
    id: root

    required property var popouts

    readonly property var groups: {
        const activeAddr = Hypr.activeToplevel?.address ?? "";
        const byClass = new Map();
        for (const t of (Hypr.toplevels?.values ?? [])) {
            const cls = t?.lastIpcObject?.class ?? "";
            const key = cls.toLowerCase();
            if (!key) continue;
            if (!byClass.has(key)) byClass.set(key, { cls, key, windows: [] });
            byClass.get(key).windows.push({
                cls, title: t?.title ?? cls, address: t?.address ?? "",
                active: (t?.address ?? "") === activeAddr, workspace: t?.workspace?.id ?? 0
            });
        }
        return Array.from(byClass.values());
    }

    spacing: Tokens.spacing.small

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredWidth: 310
        spacing: Tokens.spacing.small
        StyledText {
            Layout.fillWidth: true
            text: Tr.tr("Running apps")
            font: Tokens.font.title.small
            color: Colours.palette.m3onSurface
        }
        StyledRect {
            implicitWidth: countText.implicitWidth + Tokens.padding.medium * 2
            implicitHeight: countText.implicitHeight + 6
            radius: Tokens.rounding.full
            color: Colours.palette.m3secondaryContainer
            StyledText {
                id: countText
                anchors.centerIn: parent
                text: root.groups.reduce((a, g) => a + g.windows.length, 0).toString()
                font: Tokens.font.label.medium
                color: Colours.palette.m3onSecondaryContainer
            }
        }
    }

    StyledRect {
        Layout.fillWidth: true
        Layout.preferredWidth: 310
        visible: root.groups.length === 0
        implicitHeight: 96
        radius: Tokens.rounding.large
        color: Colours.tPalette.m3surfaceContainerLow
        ColumnLayout {
            anchors.centerIn: parent
            spacing: Tokens.spacing.small
            MaterialIcon { Layout.alignment: Qt.AlignHCenter; text: "widgets"; color: Colours.palette.m3outline; fontStyle: Tokens.font.icon.large }
            StyledText { Layout.alignment: Qt.AlignHCenter; text: Tr.tr("No running apps"); color: Colours.palette.m3onSurfaceVariant; font: Tokens.font.body.medium }
        }
    }

    Repeater {
        model: root.groups
        delegate: StyledRect {
            id: groupCard
            required property var modelData
            Layout.fillWidth: true
            Layout.preferredWidth: 310
            radius: Tokens.rounding.large
            color: Colours.tPalette.m3surfaceContainerLow
            border.width: 1
            border.color: Qt.alpha(Colours.palette.m3outlineVariant, 0.18)
            implicitHeight: groupCol.implicitHeight + Tokens.padding.medium * 2

            readonly property string base: "/home/souwede/.local/share/icons/Fluent-Souwede-Blue/scalable/apps/"
            property int iconIdx: 0
            readonly property var candidates: {
                const cls = modelData.cls || ""; const lower = cls.toLowerCase();
                const entryIcon = DesktopEntries.heuristicLookup(cls)?.icon ?? "";
                const c = []; const add = v => { if (v && !c.includes(v)) c.push(v); };
                add(entryIcon); add(lower); add(cls); add(lower.replace(/\s+/g, "-"));
                if (lower.includes("firefox")) add("firefox");
                if (lower.includes("code")) add("visual-studio-code");
                if (lower.includes("terminal")) add("utilities-terminal");
                return c.map(n => "file://" + base + n + ".svg");
            }
            readonly property bool hasActive: modelData.windows.some(w => w.active)

            ColumnLayout {
                id: groupCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: Tokens.padding.medium
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small
                    Item {
                        implicitWidth: 26; implicitHeight: 26
                        StyledRect { anchors.fill: parent; radius: 8; color: groupCard.hasActive ? Colours.palette.m3secondaryContainer : "transparent" }
                        Image {
                            id: gIcon
                            anchors.centerIn: parent; width: 20; height: 20
                            asynchronous: true; mipmap: true; fillMode: Image.PreserveAspectFit
                            source: groupCard.iconIdx < groupCard.candidates.length ? groupCard.candidates[groupCard.iconIdx] : ""
                            visible: status === Image.Ready
                            onStatusChanged: { if (status === Image.Error && groupCard.iconIdx < groupCard.candidates.length - 1) groupCard.iconIdx++; }
                        }
                        IconImage { anchors.centerIn: parent; implicitSize: 20; asynchronous: true; mipmap: true; source: Icons.getAppIcon(groupCard.modelData.cls, "application-x-executable"); visible: !gIcon.visible }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: groupCard.modelData.cls
                        font: Tokens.font.label.large
                        color: Colours.palette.m3onSurface
                        elide: Text.ElideRight
                    }
                    StyledRect {
                        visible: groupCard.modelData.windows.length > 1
                        implicitWidth: wc.implicitWidth + 10; implicitHeight: 18; radius: 9
                        color: Colours.palette.m3surfaceContainerHighest
                        StyledText { id: wc; anchors.centerIn: parent; text: groupCard.modelData.windows.length.toString(); font: Tokens.font.label.small; color: Colours.palette.m3onSurfaceVariant }
                    }
                }

                Repeater {
                    model: groupCard.modelData.windows
                    delegate: StyledRect {
                        id: row
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: rowLayout.implicitHeight + 10
                        radius: Tokens.rounding.medium
                        color: modelData.active ? Colours.palette.m3secondaryContainer : hover.hovered ? Qt.alpha(Colours.palette.m3onSurface, 0.05) : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }

                        StateLayer {
                            radius: parent.radius
                            color: row.modelData.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
                            function onClicked(): void {
                                if (row.modelData.address) Hypr.dispatch(`focuswindow address:${row.modelData.address}`);
                                root.popouts.hasCurrent = false;
                            }
                        }
                        HoverHandler { id: hover }

                        RowLayout {
                            id: rowLayout
                            anchors.fill: parent
                            anchors.leftMargin: Tokens.padding.small
                            anchors.rightMargin: 2
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Tokens.spacing.small

                            Rectangle { implicitWidth: 4; implicitHeight: row.modelData.active ? 16 : 4; radius: 2; color: row.modelData.active ? Colours.palette.m3primary : Colours.palette.m3outlineVariant; Layout.alignment: Qt.AlignVCenter; Behavior on implicitHeight { NumberAnimation { duration: 120 } } }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                StyledText {
                                    Layout.fillWidth: true
                                    text: row.modelData.title || row.modelData.cls
                                    elide: Text.ElideRight
                                    font: Tokens.font.body.small
                                    color: row.modelData.active ? Colours.palette.m3onSecondaryContainer : Colours.palette.m3onSurface
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    visible: row.modelData.workspace > 0
                                    text: Tr.tr("Workspace %1").arg(row.modelData.workspace)
                                    font: Tokens.font.label.small
                                    color: row.modelData.active ? Qt.alpha(Colours.palette.m3onSecondaryContainer, 0.7) : Colours.palette.m3onSurfaceVariant
                                    elide: Text.ElideRight
                                }
                            }

                            IconButton {
                                Layout.alignment: Qt.AlignVCenter
                                icon: "close"
                                type: IconButton.Text
                                font.pointSize: Tokens.font.icon.small.pointSize
                                onClicked: { if (row.modelData.address) Hypr.dispatch(`closewindow address:${row.modelData.address}`); }
                            }
                        }
                    }
                }
            }
        }
    }
}
