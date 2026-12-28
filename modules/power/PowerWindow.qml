pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.animations
import qs.components
import qs.services

Scope {
    id: root

    property bool loaded: false

    Component.onCompleted: () => loaded = GlobalState.power

    Connections {
        function onPowerChanged() {
            if (GlobalState.power)
                root.loaded = true;
        }

        target: GlobalState
    }

    Loader {
        active: root.loaded

        sourceComponent: ShellSurface {
            id: win

            property real targetOpacity: 0

            //compositor pick the focused monitor
            name: `power:${screen.name}`

            WlrLayershell.keyboardFocus: GlobalState.power ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore

            Component.onCompleted: targetOpacity = 0.7

            SMArea {
                onClicked: grab.cleared()
            }

            Behavior on color {
                Tint {}
            }

            HyprlandFocusGrab {
                id: grab

                windows: [win]
                active: root.loaded
                onCleared: {
                    GlobalState.power = false;
                    win.targetOpacity = 0;
                }
            }

            anchors {
                top: true
                left: true
                right: true
                bottom: true
            }

            PowerContent {
                id: powerContent

                anchors.fill: parent
                onClosed: {
                    if (!GlobalState.power)
                        root.loaded = false;
                }
            }
        }
    }
}
