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

    Component.onCompleted: loaded = Network.authActive

    Connections {
        function onAuthActiveChanged() {
            if (Network.authActive)
                root.loaded = true;
        }

        target: Network
    }

    Loader {
        active: root.loaded

        sourceComponent: ShellSurface {
            id: win

            name: `wifi-auth:${screen.name}`

            WlrLayershell.keyboardFocus: Network.authActive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore

            mask: Region {
                item: dialog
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
                onCleared: Network.cancelAuth()
            }

            AuthDialog {
                id: dialog

                anchors.centerIn: parent

                active: Network.authActive
                fallbackIcon: "wifi_password"
                title: qsTr("Wi-Fi password required")
                message: qsTr("Enter the password for “%1”").arg(Network.authSsid)
                prompt: qsTr("Password")
                confirmText: qsTr("Connect")
                showField: true
                canRespond: !Network.authBusy
                messageText: Network.authError
                isError: Network.authError !== ""

                onSubmitted: password => Network.submitPassword(password)
                onCancelled: Network.cancelAuth()
                onClosed: {
                    if (!Network.authActive)
                        root.loaded = false;
                }

                Connections {
                    function onAuthSsidChanged() {
                        dialog.reset();
                    }

                    target: Network
                }
            }
        }
    }
}
