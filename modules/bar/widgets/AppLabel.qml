pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.animations
import qs.components
import qs.config
import qs.services

BarWidget {
    id: root

    property color text_color: Colors.on_surface

    readonly property HyprlandWorkspace activeWs: HyprlandService.workspacesForMonitor(targetScreen).find(w => w.active) ?? null
    readonly property bool iconVisible: true
    readonly property HyprlandToplevel activeToplevel: HyprlandService.activeWindowForWorkspace(activeWs)
    readonly property DesktopEntry app: Apps.getTopLevelEntry(activeToplevel)
    readonly property string icon: Apps.getIcon(app)
    readonly property string appName: app?.name ?? fallback
    readonly property string appTitle: activeToplevel?.title ?? ""
    readonly property string fallback: "Desktop"

    property string shownAppName: ""
    property string shownAppTitle: ""
    property string shownAppIcon: Apps.getIcon(app) ?? ""

    function sync() {
        shownAppName = appName;
        shownAppTitle = appTitle;
        shownAppIcon = icon;
    }

    implicitWidth: layout.implicitWidth + 2 * padding
    hovered: area.containsMouse

    Component.onCompleted: sync()
    onAppChanged: swap.restart()
    onAppTitleChanged: swap.restart()

    opacity: swap.level
    transform: Translate {
        y: swap.offset //qmllint disable
    }

    STooltip {
        anchorItem: root
        active: area.containsMouse
        position: "bottom"
        delay: 400
        timeout: 4000
        text: root.shownAppTitle
    }

    SwapTransition {
        id: swap

        drift: Utils.s(4)
        onCommit: root.sync()
    }

    RowLayout {
        id: layout

        anchors.centerIn: parent
        spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

        IconImage {
            id: appIconL

            Layout.alignment: Qt.AlignVCenter
            visible: root.iconVisible && root.shownAppName !== root.fallback
            source: root.shownAppIcon
            implicitSize: Utils.s(Tokens.iconSize.big) //qmllint disable missing-property
            backer.sourceSize: Qt.size(implicitSize, implicitSize)
            smooth: true
        }

        SText {
            id: appNameT

            text: root.shownAppName
            Layout.maximumWidth: Utils.s(Tokens.maxTextSize)
            Layout.alignment: Qt.AlignVCenter
        }

        SText {
            id: appTitleT

            visible: root.shownAppTitle !== ""
            text: root.shownAppTitle
            alt: true
            Layout.maximumWidth: Utils.s(Tokens.maxTextSize)
            Layout.alignment: Qt.AlignVCenter
        }
    }

    SMArea {
        id: area

        onPressed: mouse => root.pressed(mouse.x, mouse.y)
        onReleased: root.released()
        onCanceled: root.released()
    }

    Behavior on implicitWidth {
        Settle {}
    }
}
