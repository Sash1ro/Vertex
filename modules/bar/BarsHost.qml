pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.animations
import qs.components
import qs.config
import qs.enums
import qs.services
import "./widgets"
import "./popups"

Variants {
    model: Quickshell.screens

    Scope {
        id: scope

        required property ShellScreen modelData

        ShellSurface {
            id: barWindow

            readonly property int position: GlobalState.barPosition
            readonly property int type: Cache.bar.type //qmllint disable missing-property
            readonly property real islandPadding: Utils.s(8)
            readonly property bool vertical: position === Bar.Left || position === Bar.Right
            readonly property real barHeight: Utils.s(Cache.bar.height) //qmllint disable missing-property
            readonly property real shadowPad: 32
            readonly property int dirX: position === Bar.Left ? 1 : position === Bar.Right ? -1 : 0
            readonly property int dirY: position === Bar.Top ? 1 : position === Bar.Bottom ? -1 : 0
            readonly property real defSpacing: Utils.s(Tokens.spacing.medium) //qmllint disable missing-property

            //qmllint disable missing-property
            readonly property bool flush: Cache.bar.autohide || hidden || HyprlandService.fullscreenOnScreen(barWindow.screen) || Cache.bar.margins === 0
            //qmllint enable missing-property

            readonly property bool hidden: {
                if (Lock.locked)
                    return true;
                if (hover.hovered || (PopupService.open && PopupService.screenName === barWindow.screen.name))
                    return false;

                if (Cache.bar.autohide) //qmllint disable missing-property
                    return true;

                return HyprlandService.fullscreenOnScreen(barWindow.screen);
            }

            name: `bar-${screen.name}`
            screen: scope.modelData
            implicitWidth: vertical ? barHeight + shadowPad : 0
            implicitHeight: vertical ? 0 : barHeight + shadowPad
            exclusiveZone: Cache.bar.autohide ? 0 : barHeight //qmllint disable missing-property

            WlrLayershell.layer: WlrLayer.Overlay
            aboveWindows: true
            anchors.left: vertical ? position === Bar.Left : true
            anchors.right: vertical ? position === Bar.Right : true
            anchors.top: vertical ? true : position === Bar.Top
            anchors.bottom: vertical ? true : position === Bar.Bottom

            color: "transparent"

            mask: Region {
                item: content
            }

            margins { //qmllint disable
                top: barWindow.flush ? 0 : Cache.bar.margins //qmllint disable missing-property
                left: barWindow.flush ? 0 : Cache.bar.margins //qmllint disable missing-property
                right: barWindow.flush ? 0 : Cache.bar.margins //qmllint disable missing-property
                bottom: barWindow.flush ? 0 : Cache.bar.margins //qmllint disable missing-property
            }

            HoverHandler {
                id: hover
            }

            BarPopups {
                targetScreen: scope.modelData
                bar: barWindow
            }

            Component {
                id: leftRow

                Row {
                    spacing: barWindow.defSpacing

                    Icon {
                        bar: barWindow
                        targetScreen: barWindow.screen
                    }

                    Workspaces {
                        bar: barWindow
                        targetScreen: barWindow.screen //qmllint disable missing-type
                    }

                    Music {
                        bar: barWindow
                        targetScreen: barWindow.screen //qmllint disable missing-type
                    }
                }
            }

            Component {
                id: centerRow

                Row {
                    spacing: barWindow.defSpacing

                    AppLabel {
                        bar: barWindow
                        targetScreen: barWindow.screen //qmllint disable missing-type
                    }
                }
            }

            Component {
                id: rightRow

                Row {
                    spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

                    Tray {
                        bar: barWindow
                        targetScreen: barWindow.screen //qmllint disable missing-type
                    }
                    Actions {
                        bar: barWindow
                        targetScreen: barWindow.screen //qmllint disable missing-type
                    }

                    Clock {
                        bar: barWindow
                        targetScreen: barWindow.screen //qmllint disable missing-type
                    }
                }
            }

            Component {
                id: leftColumn

                Column {
                    spacing: Utils.s(18)
                }
            }

            Component {
                id: centerColumn

                Column {}
            }

            Component {
                id: rightColumn

                Column {}
            }

            Item {
                id: content

                width: barWindow.vertical ? barWindow.barHeight : parent.width
                height: barWindow.vertical ? parent.height : barWindow.barHeight

                x: {
                    if (barWindow.position === Bar.Left)
                        return barWindow.hidden ? -width + 5 : 0;
                    if (barWindow.position === Bar.Right)
                        return barWindow.hidden ? parent.width - 5 : parent.width - width;
                    return 0;
                }

                y: {
                    if (barWindow.position === Bar.Top)
                        return barWindow.hidden ? -height + 5 : 0;
                    if (barWindow.position === Bar.Bottom)
                        return barWindow.hidden ? parent.height - 5 : parent.height - height;
                    return 0;
                }

                opacity: barWindow.hidden ? 0 : 1

                Behavior on opacity {
                    Fade {}
                }

                Behavior on x {
                    Reposition {}
                }

                Behavior on y {
                    Reposition {}
                }

                Rectangle {
                    id: bg

                    anchors.fill: parent
                    color: Colors.getBg()
                    radius: barWindow.flush && barWindow.type === Bar.Full ? 0 : Cache.bar.cornerRadius //qmllint disable missing-property
                    visible: barWindow.type === Bar.Full
                }

                Repeater {
                    model: barWindow.type === Bar.Island ? [leftLoader, centerLoader, rightLoader] : []

                    Rectangle {
                        required property Item modelData

                        readonly property bool marginExposed: Cache.bar.margins > 0
                        readonly property bool touchesTop: !barWindow.vertical && barWindow.position === Bar.Top
                        readonly property bool touchesBottom: !barWindow.vertical && barWindow.position === Bar.Bottom
                        readonly property bool touchesLeft: barWindow.vertical ? barWindow.position === Bar.Left : modelData === leftLoader
                        readonly property bool touchesRight: barWindow.vertical ? barWindow.position === Bar.Right : modelData === rightLoader

                        x: barWindow.vertical ? 0 : modelData.x - barWindow.islandPadding
                        y: barWindow.vertical ? modelData.y - barWindow.islandPadding : 0
                        width: barWindow.vertical ? content.width : modelData.width + barWindow.islandPadding * 2
                        height: barWindow.vertical ? modelData.height + barWindow.islandPadding * 2 : content.height
                        color: Colors.getBg()
                        topLeftRadius: marginExposed || !(touchesTop || touchesLeft) ? Cache.bar.cornerRadius : 0 //qmllint disable missing-property
                        topRightRadius: marginExposed || !(touchesTop || touchesRight) ? Cache.bar.cornerRadius : 0 //qmllint disable missing-property
                        bottomLeftRadius: marginExposed || !(touchesBottom || touchesLeft) ? Cache.bar.cornerRadius : 0 //qmllint disable missing-property
                        bottomRightRadius: marginExposed || !(touchesBottom || touchesRight) ? Cache.bar.cornerRadius : 0 //qmllint disable missing-property
                    }
                }

                Loader {
                    id: leftLoader

                    sourceComponent: barWindow.vertical ? leftColumn : leftRow
                    anchors.left: barWindow.vertical ? undefined : content.left
                    anchors.leftMargin: Utils.s(8)
                    anchors.top: barWindow.vertical ? content.top : undefined
                    anchors.topMargin: Utils.s(8)
                    anchors.verticalCenter: barWindow.vertical ? undefined : content.verticalCenter
                    anchors.horizontalCenter: barWindow.vertical ? content.horizontalCenter : undefined
                }

                Loader {
                    id: centerLoader

                    sourceComponent: barWindow.vertical ? centerColumn : centerRow
                    anchors.centerIn: content
                }

                Loader {
                    id: rightLoader

                    sourceComponent: barWindow.vertical ? rightColumn : rightRow
                    anchors.right: barWindow.vertical ? undefined : content.right
                    anchors.rightMargin: Utils.s(8)
                    anchors.bottom: barWindow.vertical ? content.bottom : undefined
                    anchors.bottomMargin: Utils.s(8)
                    anchors.verticalCenter: barWindow.vertical ? undefined : content.verticalCenter
                    anchors.horizontalCenter: barWindow.vertical ? content.horizontalCenter : undefined
                }
            }
        }
    }
}
