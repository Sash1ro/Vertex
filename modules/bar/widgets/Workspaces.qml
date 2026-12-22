pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.animations
import qs.components
import qs.config
import qs.enums
import qs.services

BarWidget {
    id: root

    readonly property real slot: Utils.s(20) // minimum pill width
    readonly property real gap: Utils.s(6)
    readonly property real pad: Utils.s(0)
    readonly property real textPad: Utils.s(8) // extra room around named labels
    readonly property real lineInset: Utils.s(6)
    readonly property real lineDrop: Utils.s(10)
    readonly property int iconType: Widget.Number
    readonly property int indicatorType: Widget.Underline

    property Item activeItem: null
    property bool ready: false

    function retarget() {
        const it = root.activeItem;
        if (!it)
            return;
        const left = row.x + it.x;
        const inset = root.indicatorType === Widget.Underline ? root.lineInset : 0;
        line.moveTo(left + inset, left + it.width - inset);
    }

    onActiveItemChanged: retarget()

    Component.onCompleted: {
        retarget();
        Qt.callLater(() => root.ready = true);
    }

    implicitWidth: Math.ceil(pad * 2 + row.implicitWidth)

    Connections {
        function onXChanged() {
            root.retarget();
        }
        function onWidthChanged() {
            root.retarget();
        }

        target: root.activeItem
    }

    SMArea {
        onWheelUp: HyprlandService.nextWorkspace()
        onWheelDown: HyprlandService.previousWorkspace()
    }

    StretchBar {
        id: line

        visible: root.activeItem !== null
        animated: root.ready
        height: root.indicatorType === Widget.Underline ? Math.round(Utils.s(1.5)) : row.implicitHeight
        radius: root.indicatorType === Widget.Underline ? height / 2 : Utils.s(Tokens.radius.small)
        y: root.indicatorType === Widget.Underline ? Math.round(root.height / 2 + root.lineDrop) : row.y
        color: Colors.primary
    }

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        x: root.pad
        spacing: root.gap

        Repeater {
            id: wRep

            model: HyprlandService.workspacesForMonitor(root.targetScreen)

            delegate: Item {
                id: pill

                required property HyprlandWorkspace modelData
                required property int index

                readonly property bool isVisible: modelData.active
                readonly property bool isEmpty: modelData.toplevels.values.length === 0
                readonly property bool hovered: hh.hovered

                onIsVisibleChanged: if (isVisible)
                    root.activeItem = pill
                Component.onCompleted: if (isVisible)
                    root.activeItem = pill

                implicitWidth: Math.max(root.slot, Math.ceil(wname.implicitWidth) + root.textPad)
                implicitHeight: Math.max(root.slot, Math.ceil(wname.implicitHeight) + root.textPad)
                width: implicitWidth
                height: implicitHeight

                SText {
                    id: wname

                    anchors.centerIn: parent
                    text: root.iconType === Widget.Number ? pill.modelData.name : Utils.numberToKanji(pill.modelData.name)
                    color: !pill.isEmpty && !pill.isVisible ? Colors.on_surface_variant : pill.isEmpty && !pill.isVisible ? Colors.on_surface_variant : root.indicatorType === Widget.Underline ? Colors.primary : Colors.on_primary
                    opacity: pill.isVisible ? 1 : pill.hovered ? 0.7 : (pill.isEmpty ? 0.25 : 1)
                    font.weight: root.iconType === Widget.Number ? 450 : 500

                    Behavior on opacity {
                        Fade {}
                    }
                }

                HoverHandler {
                    id: hh

                    cursorShape: Qt.PointingHandCursor
                }

                SMArea {
                    onLeftClicked: pill.modelData.activate()
                    onWheelUp: HyprlandService.nextWorkspace()
                    onWheelDown: HyprlandService.previousWorkspace()
                }
            }
        }
    }
}
