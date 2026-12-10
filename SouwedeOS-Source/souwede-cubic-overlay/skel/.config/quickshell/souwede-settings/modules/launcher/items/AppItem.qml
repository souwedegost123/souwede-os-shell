import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import qs.components
import qs.services
import qs.utils
import qs.modules.launcher.services

Item {
    id: root

    required property DesktopEntry modelData
    required property ScreenState screenState

    implicitHeight: Tokens.sizes.launcher.itemHeight

    anchors.left: parent?.left
    anchors.right: parent?.right

    StateLayer {
        radius: Tokens.rounding.large
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        function onClicked(event): void {
            if (event.button === Qt.RightButton) {
                const id = root.modelData?.id ?? "";
                if (!id) return;
                const wasPinned = DockState.isPinned(id);
                DockState.togglePin(id);
                try { Toaster.toast(wasPinned ? Tr.tr("Unpinned from dock") : Tr.tr("Pinned to dock"), root.modelData?.name ?? id, wasPinned ? "keep_off" : "keep"); } catch (e) { Quickshell.execDetached(["notify-send", "-a", "Souwede OS", wasPinned ? "Unpinned from dock" : "Pinned to dock", root.modelData?.name ?? id]); }
                return;
            }
            Apps.launch(root.modelData);
            root.screenState.launcher = false;
        }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.medium
        anchors.margins: Tokens.padding.small

        IconImage {
            id: icon

            asynchronous: true
            source: Quickshell.iconPath(root.modelData?.icon, "image-missing")
            implicitSize: parent.height * 0.8

            anchors.verticalCenter: parent.verticalCenter
        }

        Item {
            anchors.left: icon.right
            anchors.leftMargin: Tokens.spacing.medium
            anchors.verticalCenter: icon.verticalCenter

            implicitWidth: parent.width - icon.width - favouriteIcon.width
            implicitHeight: name.implicitHeight + comment.implicitHeight

            StyledText {
                id: name

                text: root.modelData?.name ?? ""
                font: Tokens.font.body.medium
            }

            StyledText {
                id: comment

                text: (root.modelData?.comment || root.modelData?.genericName || root.modelData?.name) ?? ""
                font: Tokens.font.body.small
                color: Colours.palette.m3outline

                elide: Text.ElideRight
                width: root.width - icon.width - favouriteIcon.width - Tokens.rounding.extraLargeIncreased

                anchors.top: name.bottom
            }
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            spacing: Tokens.spacing.small

            Loader {
                asynchronous: true
                active: !!root.modelData && DockState.isPinned(root.modelData.id)
                visible: active
                sourceComponent: MaterialIcon {
                    text: "keep"
                    fill: 1
                    color: Colours.palette.m3primary
                    font.pointSize: Appearance.font.size.small
                }
            }

            Loader {
                id: favouriteIcon
                asynchronous: true
                active: root.modelData && Strings.testRegexList(GlobalConfig.launcher.favouriteApps, root.modelData.id)
                sourceComponent: MaterialIcon {
                    text: "favorite"
                    fill: 1
                    color: Colours.palette.m3primary
                }
            }
        }
    }
}
