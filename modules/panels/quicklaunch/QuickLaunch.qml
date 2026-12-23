pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.animations
import qs.components
import qs.config
import qs.enums
import qs.services
import "modes"

ShellPanel {
    id: root

    readonly property int contentWidth: Utils.s(480)
    readonly property string query: header.text
    readonly property string finalQuery: query.trim().toLowerCase()
    readonly property int kind: PanelService.payload ?? LauncherType.Runner

    //order matter here, appsMode in the end bc its the default mode
    readonly property var modeList: [commandMode, mathsMode, shortcutsMode, clipMode, filesMode, appsMode]
    readonly property LauncherMode mode: modeList.find(m => m.accepts(kind, finalQuery)) ?? noMode

    readonly property var filtered: mode.items(finalQuery)
    readonly property bool isBlank: finalQuery === ""
    readonly property string emptyIcon: isBlank ? mode.emptyIcon : mode.notFoundIcon
    readonly property string emptyText: isBlank ? mode.emptyText : mode.notFoundText

    function submit() {
        if (!mode.customSubmit)
            return list.activateCurrent();
        if (mode.submit(query))
            PanelService.requestClose();
    }

    popupId: PopupId.QuickLaunch
    alignment: PanelPosition.Center
    padding: Utils.s(Tokens.spacing.big) //qmllint disable missing-property

    onKindChanged: header.text = ""

    clip: true
    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight

    Component.onCompleted: header.focusInput()

    CommandMode {
        id: commandMode
    }
    MathsMode {
        id: mathsMode
    }
    ShortcutsMode {
        id: shortcutsMode
    }
    ClipMode {
        id: clipMode
    }
    FilesMode {
        id: filesMode
    }
    AppsMode {
        id: appsMode
    }
    LauncherMode {
        id: noMode
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: 0

        SearchHeader {
            id: header

            Layout.fillWidth: true
            Layout.preferredWidth: root.contentWidth
            icon: root.mode.icon
            placeholder: root.mode.placeholder
            onAccepted: root.submit()
            onKeyPressed: event => event.accepted = list.handleKey(event)
        }

        SelectionList {
            id: list

            Layout.fillWidth: true
            values: root.filtered

            onActivated: index => {
                header.focusInput();

                const item = root.filtered[index];
                if (!item)
                    return;

                const keepOpen = root.mode.keepOpen;
                root.mode.activate(item);

                if (!keepOpen)
                    PanelService.requestClose();
            }

            delegate: SelectionRow {
                id: cell

                required property var modelData
                readonly property var viewRow: root.mode.row(modelData)

                spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

                IconImage {
                    visible: cell.viewRow.appIcon !== undefined
                    Layout.alignment: Qt.AlignVCenter
                    source: cell.viewRow.appIcon ?? ""
                    implicitSize: Utils.s(Tokens.iconSize.xxl) //qmllint disable missing-property
                }

                LoadedImage {
                    visible: cell.viewRow.thumb !== ""
                    active: visible
                    sourceSize: Qt.size(128, 128)
                    radius: Utils.s(4)
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: Utils.s(Tokens.iconSize.xxl) //qmllint disable missing-property
                    Layout.preferredHeight: Utils.s(Tokens.iconSize.xxl) //qmllint disable missing-property
                    source: cell.viewRow.thumb
                }

                TextIcon {
                    visible: cell.viewRow.glyph !== ""
                    color: Colors.on_surface
                    size: Tokens.iconSize.huge //qmllint disable missing-property
                    text: cell.viewRow.glyph
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    SText {
                        Layout.fillWidth: true
                        text: cell?.viewRow?.title?.replace(/\n/g, " ") ?? ""
                    }

                    SText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        alt: true
                        text: cell?.viewRow?.comment?.replace(/\n/g, " ") ?? ""
                    }
                }

                TextIcon {
                    color: Colors.on_surface_variant
                    text: "keyboard_return"
                    visible: opacity > 0
                    opacity: cell.current ? 1 : 0
                    scale: cell.current ? 1 : 0.4
                    transformOrigin: Item.Right

                    Behavior on opacity {
                        Fade {}
                    }
                    Behavior on scale {
                        Pop {}
                    }
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

                TextIcon {
                    id: stateIcon

                    anchors.verticalCenter: parent.verticalCenter
                    color: Colors.on_surface_variant
                    text: root.mode.loading ? "hourglass_top" : root.emptyIcon

                    Loading {
                        target: stateIcon
                        running: root.mode.loading
                    }
                }

                SText {
                    anchors.verticalCenter: parent.verticalCenter
                    alt: true
                    text: root.mode.loading ? qsTr("Looking for results") : root.emptyText
                }
            }
        }
    }
}
