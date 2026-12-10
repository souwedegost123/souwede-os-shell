pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.components.containers
import qs.services
import qs.utils
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Updates")

    property bool checking: false
    property bool installing: false
    property bool checked: false
    property bool restartRequired: false
    property string statusText: Tr.tr("Keep Souwede Shell secure and up to date.")
    property string errorText: ""
    property var packages: []
    property int updateCount: 0
    property string lastChecked: ""
    property string osPretty: "Souwede Shell"

    function refresh(): void {
        if (root.checking || root.installing) return;
        root.checking = true;
        root.checked = false;
        root.errorText = "";
        root.statusText = Tr.tr("Checking for updates...");
        root.packages = [];
        root.updateCount = 0;
        checkProc.command = ["sh", "-c", "apt list --upgradable 2>/dev/null | tail -n +2"];
        checkProc.running = true;
    }

    function installUpdates(): void {
        if (root.installing || root.checking || root.updateCount === 0) return;
        root.installing = true;
        root.errorText = "";
        root.statusText = Tr.tr("Installing updates... This may take a while.");
        installProc.command = ["pkexec", "sh", "-c", "apt-get update && apt-get -y upgrade"];
        installProc.running = true;
    }

    function checkRestart(): void {
        restartProc.running = true;
    }

    Component.onCompleted: { refresh(); checkRestart(); }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.large

        Item {
            id: procs
            visible: false
            width: 0; height: 0
            Layout.preferredWidth: 0
            Layout.preferredHeight: 0

            Process {
                id: restartProc
                command: ["sh", "-c", "[ -f /var/run/reboot-required ] && echo yes || echo no"]
                stdout: StdioCollector {
                    onStreamFinished: root.restartRequired = text.trim() === "yes"
                }
            }

            Process {
                id: checkProc
                stdout: StdioCollector {
                    onStreamFinished: {
                        const lines = text.split("\n").map(l => l.trim()).filter(l => l.length > 0);
                        const pkgs = [];
                        for (const line of lines) {
                            const name = line.split("/")[0];
                            const m = line.match(/\s([^\s]+)\s+\S+\s+\[upgradable from:\s+([^\]]+)\]/);
                            pkgs.push({ name: name, version: m ? m[1] : "", oldVersion: m ? m[2] : "" });
                        }
                        root.packages = pkgs;
                        root.updateCount = pkgs.length;
                        root.checking = false;
                        root.checked = true;
                        root.lastChecked = Qt.formatTime(new Date(), "hh:mm");
                        root.checkRestart();
                        if (pkgs.length > 0)
                            root.statusText = Tr.tr("%1 update%2 available").arg(pkgs.length).arg(pkgs.length === 1 ? "" : "s");
                        else if (root.restartRequired)
                            root.statusText = Tr.tr("Updates installed. Restart required to finish.");
                        else
                            root.statusText = Tr.tr("You're up to date.");
                    }
                }
                stderr: StdioCollector {
                    onStreamFinished: {
                        if (text.trim().length > 0 && !root.checked) root.errorText = text.trim().split("\n").slice(-1)[0];
                    }
                }
                onExited: code => {
                    if (code !== 0 && root.checking) {
                        root.checking = false;
                        root.checked = true;
                        if (!root.errorText) root.errorText = Tr.tr("Could not check for updates.");
                        root.statusText = Tr.tr("Update check failed.");
                    }
                }
            }

            Process {
                id: installProc
                stdout: StdioCollector { onStreamFinished: {} }
                stderr: StdioCollector {
                    onStreamFinished: {
                        if (text.trim().length > 0) root.errorText = text.trim().split("\n").slice(-1)[0];
                    }
                }
                onExited: code => {
                    root.installing = false;
                    if (code === 0) {
                        root.statusText = Tr.tr("Updates installed successfully.");
                        root.errorText = "";
                        root.checkRestart();
                        root.refresh();
                    } else {
                        root.statusText = Tr.tr("Installation did not complete.");
                        if (!root.errorText) root.errorText = Tr.tr("Install exited with code %1.").arg(code);
                    }
                }
            }

            Process {
                id: rebootProc
                command: ["systemctl", "reboot"]
            }
        }

        // Hero
        StyledRect {
            Layout.fillWidth: true
            radius: Tokens.rounding.extraLarge
            color: Colours.palette.m3surfaceContainer
            implicitHeight: heroCol.implicitHeight + Tokens.padding.extraLarge * 2
            clip: true

            Rectangle {
                width: 180; height: 180; radius: 90
                anchors.right: parent.right; anchors.top: parent.top
                anchors.rightMargin: -40; anchors.topMargin: -40
                color: root.updateCount > 0 ? Colours.palette.m3primary : (root.restartRequired ? Colours.palette.m3tertiary : Colours.palette.m3secondary)
                opacity: 0.08
                Behavior on color { Anim { type: Anim.SlowEffects } }
            }

            ColumnLayout {
                id: heroCol
                anchors.fill: parent
                anchors.margins: Tokens.padding.extraLarge
                spacing: Tokens.spacing.medium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.large

                    StyledRect {
                        implicitWidth: 64; implicitHeight: 64
                        radius: Tokens.rounding.full
                        color: root.updateCount > 0 ? Colours.palette.m3primaryContainer : (root.restartRequired ? Colours.palette.m3tertiaryContainer : (root.checked ? Colours.palette.m3secondaryContainer : Colours.palette.m3surfaceContainerHigh))
                        Behavior on color { Anim {} }

                        MaterialIcon {
                            anchors.centerIn: parent
                            text: root.installing ? "downloading" : (root.checking ? "sync" : (root.updateCount > 0 ? "system_update_alt" : (root.restartRequired ? "restart_alt" : "verified")))
                            color: root.updateCount > 0 ? Colours.palette.m3onPrimaryContainer : (root.restartRequired ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onSecondaryContainer)
                            fontStyle: Tokens.font.icon.extraLarge
                            fill: (root.updateCount === 0 && root.checked && !root.restartRequired) ? 1 : 0

                            RotationAnimator on rotation {
                                from: 0; to: 360; duration: 1100; loops: Animation.Infinite
                                running: root.checking || root.installing
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StyledText {
                            Layout.fillWidth: true
                            text: root.osPretty
                            font: Tokens.font.title.large
                            color: Colours.palette.m3onSurface
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: root.statusText
                            font: Tokens.font.body.medium
                            color: Colours.palette.m3onSurfaceVariant
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small
                    visible: root.lastChecked.length > 0 || root.errorText.length > 0

                    MaterialIcon {
                        visible: root.errorText.length > 0
                        text: "error"
                        color: Colours.palette.m3error
                        fontStyle: Tokens.font.icon.small
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: root.errorText.length > 0 ? root.errorText : Tr.tr("Last checked at %1").arg(root.lastChecked)
                        font: Tokens.font.label.medium
                        color: root.errorText.length > 0 ? Colours.palette.m3error : Colours.palette.m3outline
                        wrapMode: Text.WordWrap
                    }
                }

                // Restart banner
                StyledRect {
                    Layout.fillWidth: true
                    visible: root.restartRequired && root.updateCount === 0
                    radius: Tokens.rounding.large
                    color: Colours.palette.m3tertiaryContainer
                    implicitHeight: restartRow.implicitHeight + Tokens.padding.medium * 2
                    Behavior on opacity { Anim {} }

                    RowLayout {
                        id: restartRow
                        anchors.fill: parent
                        anchors.margins: Tokens.padding.medium
                        spacing: Tokens.spacing.medium

                        MaterialIcon {
                            text: "restart_alt"
                            color: Colours.palette.m3onTertiaryContainer
                            fontStyle: Tokens.font.icon.medium
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                Layout.fillWidth: true
                                text: Tr.tr("Restart required")
                                font: Tokens.font.label.large
                                color: Colours.palette.m3onTertiaryContainer
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: Tr.tr("Restart to finish installing updates.")
                                font: Tokens.font.body.small
                                color: Colours.palette.m3onTertiaryContainer
                                opacity: 0.85
                                wrapMode: Text.WordWrap
                            }
                        }
                        IconTextButton {
                            text: Tr.tr("Restart")
                            icon: "restart_alt"
                            type: IconTextButton.Filled
                            onClicked: rebootProc.running = true
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    IconTextButton {
                        Layout.fillWidth: true
                        text: root.checking ? Tr.tr("Checking...") : Tr.tr("Check")
                        icon: "refresh"
                        type: IconTextButton.Tonal
                        disabled: root.checking || root.installing
                        onClicked: root.refresh()
                    }

                    IconTextButton {
                        Layout.fillWidth: true
                        visible: root.updateCount > 0 || root.installing
                        text: root.installing ? Tr.tr("Installing...") : Tr.tr("Install all")
                        icon: "download"
                        type: IconTextButton.Filled
                        disabled: root.checking || root.installing || root.updateCount === 0
                        onClicked: root.installUpdates()
                    }
                }
            }
        }

        // No updates state
        StyledRect {
            Layout.fillWidth: true
            visible: root.checked && root.updateCount === 0 && !root.restartRequired && !root.checking
            radius: Tokens.rounding.large
            color: Colours.palette.m3surfaceContainerLow
            implicitHeight: noUpdCol.implicitHeight + Tokens.padding.extraLarge * 2

            ColumnLayout {
                id: noUpdCol
                anchors.centerIn: parent
                width: parent.width - Tokens.padding.extraLarge * 2
                spacing: Tokens.spacing.small

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: "task_alt"
                    color: Colours.palette.m3primary
                    fontStyle: Tokens.font.icon.extraLarge
                    fill: 1
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: Tr.tr("Everything is up to date")
                    font: Tokens.font.title.medium
                    color: Colours.palette.m3onSurface
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Tr.tr("Souwede Shell has the latest updates installed.")
                    font: Tokens.font.body.medium
                    color: Colours.palette.m3onSurfaceVariant
                    wrapMode: Text.WordWrap
                }
            }
        }

        // Summary pills
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small
            visible: root.checked && (root.updateCount > 0 || root.restartRequired)

            StyledRect {
                Layout.fillWidth: true
                implicitHeight: pill1.implicitHeight + Tokens.padding.medium * 2
                radius: Tokens.rounding.large
                color: Colours.palette.m3surfaceContainerLow
                RowLayout {
                    id: pill1
                    anchors.fill: parent; anchors.margins: Tokens.padding.medium
                    spacing: Tokens.spacing.small
                    MaterialIcon { text: "inventory_2"; color: Colours.palette.m3primary; fontStyle: Tokens.font.icon.small }
                    ColumnLayout { spacing: 0; Layout.fillWidth: true
                        StyledText { text: root.updateCount.toString(); font: Tokens.font.title.medium; color: Colours.palette.m3onSurface }
                        StyledText { text: Tr.tr("Updates"); font: Tokens.font.label.small; color: Colours.palette.m3outline }
                    }
                }
            }
            StyledRect {
                Layout.fillWidth: true
                implicitHeight: pill2.implicitHeight + Tokens.padding.medium * 2
                radius: Tokens.rounding.large
                color: Colours.palette.m3surfaceContainerLow
                RowLayout {
                    id: pill2
                    anchors.fill: parent; anchors.margins: Tokens.padding.medium
                    spacing: Tokens.spacing.small
                    MaterialIcon { text: root.restartRequired ? "restart_alt" : "shield"; color: root.restartRequired ? Colours.palette.m3tertiary : (root.updateCount === 0 ? Colours.palette.m3primary : Colours.palette.m3tertiary); fontStyle: Tokens.font.icon.small; fill: 1 }
                    ColumnLayout { spacing: 0; Layout.fillWidth: true
                        StyledText { text: root.restartRequired ? Tr.tr("Restart") : (root.updateCount === 0 ? Tr.tr("Secure") : Tr.tr("Pending")); font: Tokens.font.title.medium; color: Colours.palette.m3onSurface }
                        StyledText { text: Tr.tr("Status"); font: Tokens.font.label.small; color: Colours.palette.m3outline }
                    }
                }
            }
        }

        // Updates list
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small
            visible: root.updateCount > 0

            StyledText {
                text: Tr.tr("Available updates")
                font: Tokens.font.title.medium
                color: Colours.palette.m3onSurface
            }

            StyledRect {
                Layout.fillWidth: true
                radius: Tokens.rounding.large
                color: Colours.palette.m3surfaceContainerLow
                implicitHeight: updatesCol.implicitHeight + Tokens.padding.small * 2
                clip: true

                ColumnLayout {
                    id: updatesCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Tokens.padding.small
                    spacing: 0

                    Repeater {
                        model: root.packages

                        delegate: Item {
                            id: pkgItem
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            implicitHeight: pkgRow.implicitHeight + Tokens.padding.medium * 2

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: Tokens.padding.medium
                                anchors.rightMargin: Tokens.padding.medium
                                height: 1
                                color: Colours.palette.m3outlineVariant
                                visible: pkgItem.index < root.packages.length - 1
                                opacity: 0.35
                            }

                            RowLayout {
                                id: pkgRow
                                anchors.fill: parent
                                anchors.margins: Tokens.padding.medium
                                spacing: Tokens.spacing.medium

                                StyledRect {
                                    implicitWidth: 32; implicitHeight: 32
                                    radius: Tokens.rounding.small
                                    color: Colours.palette.m3secondaryContainer
                                    MaterialIcon {
                                        anchors.centerIn: parent
                                        text: "deployed_code"
                                        color: Colours.palette.m3onSecondaryContainer
                                        fontStyle: Tokens.font.icon.small
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    StyledText {
                                        Layout.fillWidth: true
                                        text: pkgItem.modelData.name || ""
                                        font: Tokens.font.body.medium
                                        color: Colours.palette.m3onSurface
                                        elide: Text.ElideRight
                                    }
                                    StyledText {
                                        Layout.fillWidth: true
                                        visible: text.length > 0
                                        text: pkgItem.modelData.oldVersion ? (pkgItem.modelData.oldVersion + "  →  " + pkgItem.modelData.version) : (pkgItem.modelData.version || "")
                                        font: Tokens.font.label.small
                                        color: Colours.palette.m3outline
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true; implicitHeight: Tokens.spacing.large }
    }
}
