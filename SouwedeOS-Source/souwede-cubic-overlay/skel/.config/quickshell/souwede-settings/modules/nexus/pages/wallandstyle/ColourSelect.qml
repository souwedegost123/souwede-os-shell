pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Quickshell
import qs.components
import qs.components.controls
import qs.components.containers
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Colours")
    isSubPage: true

    readonly property var schemeData: JSON.parse("{\"onedark\": {\"default\": {\"primary\": \"a8c8ff\", \"secondary\": \"bbc7df\", \"tertiary\": \"ebb5ec\", \"background\": \"121317\", \"surface\": \"121317\", \"surfaceContainer\": \"1e2023\", \"onBackground\": \"e3e2e7\", \"primaryContainer\": \"7292c6\"}}, \"catppuccin\": {\"macchiato\": {\"primary\": \"bac3ff\", \"secondary\": \"c3c5e0\", \"tertiary\": \"f1b3e5\", \"background\": \"131317\", \"surface\": \"131317\", \"surfaceContainer\": \"1f1f23\", \"onBackground\": \"e4e1e7\", \"primaryContainer\": \"6a73ac\"}, \"frappe\": {\"primary\": \"b7c4ff\", \"secondary\": \"c1c5e0\", \"tertiary\": \"f1b3e6\", \"background\": \"131317\", \"surface\": \"131317\", \"surfaceContainer\": \"1f1f23\", \"onBackground\": \"e4e1e7\", \"primaryContainer\": \"6674ac\"}, \"mocha\": {\"primary\": \"c2c1ff\", \"secondary\": \"c6c4e0\", \"tertiary\": \"f5b2e0\", \"background\": \"131317\", \"surface\": \"131317\", \"surfaceContainer\": \"201f23\", \"onBackground\": \"e5e1e7\", \"primaryContainer\": \"7171ac\"}, \"latte\": {\"primary\": \"3e7b9f\", \"secondary\": \"4c6170\", \"tertiary\": \"8f659a\", \"background\": \"f8f9fc\", \"surface\": \"f8f9fc\", \"surfaceContainer\": \"edeef1\", \"onBackground\": \"191c1e\", \"primaryContainer\": \"417da2\"}}, \"tokyonight\": {\"medium\": {\"primary\": \"7AA2F7\", \"secondary\": \"9ECE6A\", \"tertiary\": \"BB9AF7\", \"background\": \"1A1B26\", \"surface\": \"24283B\", \"surfaceContainer\": \"2A2F41\", \"onBackground\": \"C0CAF5\", \"primaryContainer\": \"3B4261\"}}, \"rosepine\": {\"dawn\": {\"primary\": \"897324\", \"secondary\": \"695e3b\", \"tertiary\": \"647d3e\", \"background\": \"fff8f0\", \"surface\": \"fff8f0\", \"surfaceContainer\": \"f4ede3\", \"onBackground\": \"1e1b15\", \"primaryContainer\": \"8b7526\"}, \"moon\": {\"primary\": \"c6bfff\", \"secondary\": \"c8c3e0\", \"tertiary\": \"f9b1dd\", \"background\": \"141317\", \"surface\": \"141317\", \"surfaceContainer\": \"201f23\", \"onBackground\": \"e5e1e7\", \"primaryContainer\": \"7670ac\"}, \"main\": {\"primary\": \"c9bfff\", \"secondary\": \"c9c3e0\", \"tertiary\": \"f9b1dc\", \"background\": \"141317\", \"surface\": \"141317\", \"surfaceContainer\": \"201f23\", \"onBackground\": \"e5e1e7\", \"primaryContainer\": \"786fab\"}}, \"everblush\": {\"medium\": {\"primary\": \"8CCFB0\", \"secondary\": \"E5C76B\", \"tertiary\": \"E5A5C5\", \"background\": \"141B1E\", \"surface\": \"232A2D\", \"surfaceContainer\": \"2E3538\", \"onBackground\": \"E8E8E8\", \"primaryContainer\": \"3A4145\"}}, \"nord\": {\"medium\": {\"primary\": \"88C0D0\", \"secondary\": \"81A1C1\", \"tertiary\": \"5E81AC\", \"background\": \"2E3440\", \"surface\": \"3B4252\", \"surfaceContainer\": \"434C5E\", \"onBackground\": \"ECEFF4\", \"primaryContainer\": \"4C566A\"}}, \"solarized\": {\"medium\": {\"primary\": \"268BD2\", \"secondary\": \"2AA198\", \"tertiary\": \"6C71C4\", \"background\": \"002B36\", \"surface\": \"073642\", \"surfaceContainer\": \"094B59\", \"onBackground\": \"FDF6E3\", \"primaryContainer\": \"0D4250\"}}, \"darkgreen\": {\"hard\": {\"primary\": \"24BD5C\", \"secondary\": \"24BD5C\", \"tertiary\": \"32653E\", \"background\": \"23262D\", \"surface\": \"050505\", \"surfaceContainer\": \"0a0a0b\", \"onBackground\": \"F5F5F6\", \"primaryContainer\": \"0f1210\"}, \"medium\": {\"primary\": \"24BD5C\", \"secondary\": \"24BD5C\", \"tertiary\": \"32653E\", \"background\": \"23262D\", \"surface\": \"1E1E24\", \"surfaceContainer\": \"23262C\", \"onBackground\": \"F5F5F6\", \"primaryContainer\": \"232c29\"}}, \"dracula\": {\"medium\": {\"primary\": \"BD93F9\", \"secondary\": \"50FA7B\", \"tertiary\": \"FF79C6\", \"background\": \"282A36\", \"surface\": \"343746\", \"surfaceContainer\": \"3E4153\", \"onBackground\": \"F8F8F2\", \"primaryContainer\": \"4D4F66\"}}, \"caelestia\": {\"default\": {\"primary\": \"9bd0cc\", \"secondary\": \"b0ccc9\", \"tertiary\": \"d5efff\", \"background\": \"0a0f0f\", \"surface\": \"0a0f0f\", \"surfaceContainer\": \"131b1a\", \"onBackground\": \"dce8e6\", \"primaryContainer\": \"255b58\"}}, \"everforest\": {\"hard\": {\"primary\": \"7FBBB3\", \"secondary\": \"83C092\", \"tertiary\": \"A7C080\", \"background\": \"1E2326\", \"surface\": \"252B2E\", \"surfaceContainer\": \"2E383C\", \"onBackground\": \"D3C6AA\", \"primaryContainer\": \"414B50\"}, \"medium\": {\"primary\": \"7FBBB3\", \"secondary\": \"83C092\", \"tertiary\": \"A7C080\", \"background\": \"2D353B\", \"surface\": \"343F44\", \"surfaceContainer\": \"3D484D\", \"onBackground\": \"D3C6AA\", \"primaryContainer\": \"475258\"}, \"soft\": {\"primary\": \"7FBBB3\", \"secondary\": \"83C092\", \"tertiary\": \"A7C080\", \"background\": \"323C41\", \"surface\": \"3A454A\", \"surfaceContainer\": \"434E53\", \"onBackground\": \"D3C6AA\", \"primaryContainer\": \"4D585D\"}}, \"oldworld\": {\"default\": {\"primary\": \"aac7ff\", \"secondary\": \"bcc7df\", \"tertiary\": \"ecb4ed\", \"background\": \"121317\", \"surface\": \"121317\", \"surfaceContainer\": \"1e2023\", \"onBackground\": \"e3e2e7\", \"primaryContainer\": \"5a77ab\"}}, \"gruvbox\": {\"hard\": {\"primary\": \"85d2e7\", \"secondary\": \"aecbd4\", \"tertiary\": \"e1b7f5\", \"background\": \"101415\", \"surface\": \"101415\", \"surfaceContainer\": \"1c2021\", \"onBackground\": \"e0e3e4\", \"primaryContainer\": \"2d8194\"}, \"medium\": {\"primary\": \"81d3e0\", \"secondary\": \"adccd1\", \"tertiary\": \"ddb9f7\", \"background\": \"101415\", \"surface\": \"101415\", \"surfaceContainer\": \"1c2021\", \"onBackground\": \"e0e3e4\", \"primaryContainer\": \"28828e\"}, \"soft\": {\"primary\": \"ffb878\", \"secondary\": \"e5bfa1\", \"tertiary\": \"c6cc7a\", \"background\": \"18120e\", \"surface\": \"18120e\", \"surfaceContainer\": \"241e1a\", \"onBackground\": \"ece0d9\", \"primaryContainer\": \"c28349\"}}, \"shadotheme\": {\"default\": {\"primary\": \"bfc1ff\", \"secondary\": \"c5c4e0\", \"tertiary\": \"f4b2e2\", \"background\": \"131317\", \"surface\": \"131317\", \"surfaceContainer\": \"1f1f23\", \"onBackground\": \"e5e1e7\", \"primaryContainer\": \"6f72ac\"}}}")
    readonly property var schemeNames: Object.keys(schemeData)
    property string selectedScheme: Colours.scheme === "dynamic" ? "catppuccin" : Colours.scheme
    property string selectedFlavour: Colours.flavour || "mocha"

    function prettyName(name: string): string {
        const map = {
            onedark: "One Dark", catppuccin: "Catppuccin", tokyonight: "Tokyo Night",
            rosepine: "Rosé Pine", everblush: "Everblush", nord: "Nord",
            solarized: "Solarized", darkgreen: "Dark Green", dracula: "Dracula",
            caelestia: "Caelestia", everforest: "Everforest", oldworld: "Old World",
            gruvbox: "Gruvbox", shadotheme: "Shadotheme"
        };
        return map[name] || (name.charAt(0).toUpperCase() + name.slice(1));
    }

    function applyScheme(name: string, flav: string): void {
        selectedScheme = name;
        selectedFlavour = flav;
        Colours.setScheme(name, flav);
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.large

        // Dynamic color notice
        StyledRect {
            Layout.fillWidth: true
            visible: Colours.dynamicEnabled
            color: Colours.tPalette.m3secondaryContainer
            radius: Tokens.rounding.large
            implicitHeight: noticeRow.implicitHeight + Tokens.padding.medium * 2

            RowLayout {
                id: noticeRow
                anchors.fill: parent
                anchors.margins: Tokens.padding.medium
                spacing: Tokens.spacing.small

                MaterialIcon {
                    text: "auto_awesome"
                    color: Colours.palette.m3onSecondaryContainer
                    fontStyle: Tokens.font.icon.small
                }
                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Dynamic color is on — colors follow your wallpaper. Turn it off in Wallpaper & style to pick a scheme manually.")
                    color: Colours.palette.m3onSecondaryContainer
                    font: Tokens.font.body.medium
                    wrapMode: Text.WordWrap
                }
            }
        }

        StyledText {
            text: Tr.tr("Color scheme")
            font: Tokens.font.title.medium
            color: Colours.palette.m3onSurface
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(1, Math.floor((root.cappedWidth + Tokens.spacing.medium) / 180))
            columnSpacing: Tokens.spacing.medium
            rowSpacing: Tokens.spacing.medium

            Repeater {
                model: root.schemeNames

                delegate: Item {
                    id: card
                    required property string modelData
                    required property int index
                    readonly property string name: modelData
                    readonly property var flavours: Object.keys(root.schemeData[name] || {})
                    readonly property string activeFlav: root.selectedScheme === name ? root.selectedFlavour : flavours[0]
                    readonly property var preview: (root.schemeData[name] || {})[activeFlav] || {}
                    readonly property bool isSelected: root.selectedScheme === name && !Colours.dynamicEnabled

                    Layout.fillWidth: true
                    implicitHeight: cardInner.implicitHeight

                    StyledRect {
                        id: cardInner
                        anchors.left: parent.left
                        anchors.right: parent.right
                        implicitHeight: cardCol.implicitHeight + Tokens.padding.medium * 2
                        radius: Tokens.rounding.large
                        color: card.isSelected ? Colours.palette.m3primaryContainer : Colours.palette.m3surfaceContainer
                        border.width: card.isSelected ? 2 : 0
                        border.color: Colours.palette.m3primary
                        scale: cardMouse.pressed ? 0.97 : 1.0

                        Behavior on color { Anim {} }
                        Behavior on border.width { Anim { duration: 150 } }
                        Behavior on scale { Anim { duration: 120 } }

                        StateLayer {
                            radius: parent.radius
                            color: card.isSelected ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                            onClicked: root.applyScheme(card.name, card.activeFlav)
                        }

                        MouseArea {
                            id: cardMouse
                            anchors.fill: parent
                            acceptedButtons: Qt.NoButton
                        }

                        ColumnLayout {
                            id: cardCol
                            anchors.fill: parent
                            anchors.margins: Tokens.padding.medium
                            spacing: Tokens.spacing.small

                            // Color swatches
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Repeater {
                                    model: [
                                        "#" + (card.preview.primary || "888888"),
                                        "#" + (card.preview.secondary || "888888"),
                                        "#" + (card.preview.tertiary || "888888"),
                                        "#" + (card.preview.background || "222222")
                                    ]
                                    delegate: StyledRect {
                                        required property string modelData
                                        Layout.fillWidth: true
                                        implicitHeight: 28
                                        radius: Tokens.rounding.small
                                        color: modelData
                                        border.width: 1
                                        border.color: Qt.rgba(1,1,1,0.08)

                                        Behavior on color { Anim { type: Anim.SlowEffects } }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Tokens.spacing.extraSmall

                                StyledText {
                                    Layout.fillWidth: true
                                    text: root.prettyName(card.name)
                                    font: Tokens.font.label.large
                                    color: card.isSelected ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                                    elide: Text.ElideRight
                                }

                                MaterialIcon {
                                    visible: card.isSelected
                                    text: "check_circle"
                                    color: card.isSelected ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3primary
                                    fontStyle: Tokens.font.icon.small
                                    scale: card.isSelected ? 1 : 0
                                    Behavior on scale { Anim { duration: 200; easing.bezierCurve: Anim.emphasizedDecel } }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Flavour selector for selected scheme
        StyledRect {
            Layout.fillWidth: true
            visible: (root.schemeData[root.selectedScheme] ? Object.keys(root.schemeData[root.selectedScheme]).length : 0) > 1
            color: Colours.palette.m3surfaceContainerLow
            radius: Tokens.rounding.large
            implicitHeight: flavCol.implicitHeight + Tokens.padding.large * 2

            ColumnLayout {
                id: flavCol
                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small
                    MaterialIcon {
                        text: "tune"
                        color: Colours.palette.m3primary
                        fontStyle: Tokens.font.icon.small
                    }
                    StyledText {
                        text: Tr.tr("Flavour")
                        font: Tokens.font.title.medium
                        color: Colours.palette.m3onSurface
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    Repeater {
                        model: Object.keys(root.schemeData[root.selectedScheme] || {})

                        delegate: StyledRect {
                            id: flavChip
                            required property string modelData
                            readonly property bool active: root.selectedFlavour === modelData && root.selectedScheme !== ""
                            implicitHeight: 40
                            implicitWidth: flavLabel.implicitWidth + (active ? Tokens.padding.large * 2 + 22 : Tokens.padding.large * 2)
                            radius: Tokens.rounding.full
                            color: active ? Colours.palette.m3primaryContainer : Colours.palette.m3surfaceContainerHighest
                            border.width: active ? 0 : 1
                            border.color: Colours.palette.m3outlineVariant
                            scale: flavMouse.pressed ? 0.96 : 1.0

                            Behavior on color { Anim {} }
                            Behavior on scale { Anim { duration: 100 } }
                            Behavior on implicitWidth { Anim { duration: 180; easing.bezierCurve: Anim.emphasizedDecel } }

                            StateLayer {
                                radius: parent.radius
                                color: flavChip.active ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
                                onClicked: root.applyScheme(root.selectedScheme, flavChip.modelData)
                            }
                            MouseArea { id: flavMouse; anchors.fill: parent; acceptedButtons: Qt.NoButton }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: Tokens.spacing.extraSmall

                                MaterialIcon {
                                    visible: flavChip.active
                                    text: "check"
                                    color: Colours.palette.m3onPrimaryContainer
                                    fontStyle: Tokens.font.icon.small
                                    scale: flavChip.active ? 1 : 0
                                    Behavior on scale { Anim { duration: 180; easing.bezierCurve: Anim.emphasizedDecel } }
                                }

                                StyledText {
                                    id: flavLabel
                                    text: flavChip.modelData.charAt(0).toUpperCase() + flavChip.modelData.slice(1)
                                    font: Tokens.font.label.large
                                    color: flavChip.active ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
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
