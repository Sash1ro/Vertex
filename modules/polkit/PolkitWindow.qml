pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.services

Scope {
    id: root

    property bool loaded: false

    Component.onCompleted: loaded = Polkit.active

    Connections {
        function onActiveChanged() {
            if (Polkit.active)
                root.loaded = true;
        }

        target: Polkit
    }

    Loader {
        active: root.loaded

        sourceComponent: ShellSurface {
            id: win

            //compositor pick the focused monitor
            name: `polkit:${screen.name}`

            WlrLayershell.keyboardFocus: Polkit.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore

            mask: Region {
                item: polkitContent
            }

            anchors {
                top: true
                left: true
                right: true
                bottom: true
            }

            HyprlandFocusGrab {
                windows: [win]
                active: root.loaded
                onCleared: Polkit.cancel()
            }

            PolkitContent {
                id: polkitContent

                anchors.centerIn: parent
                onClosed: {
                    if (!Polkit.active)
                        root.loaded = false;
                }
            }
        }
    }
}
