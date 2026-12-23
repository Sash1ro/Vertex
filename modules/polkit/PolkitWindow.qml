pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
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

            anchors {
                top: true
                left: true
                right: true
                bottom: true
            }

            SMArea {
                onClicked: Polkit.cancel()
            }

            PolkitContent {
                anchors.fill: parent
                onClosed: {
                    if (!Polkit.active)
                        root.loaded = false;
                }
            }
        }
    }
}
