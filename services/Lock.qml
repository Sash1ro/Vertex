pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.animations
import qs.services
import qs.modules.lock

Singleton {
    id: root

    property bool locked: false
    property ShellScreen screen: null

    function lock() {
        lockO.locked = true;
    }

    WlSessionLock {
        id: lockO

        locked: false

        WlSessionLockSurface {
            id: lockSurface

            color: Colors.transparent
            Component.onCompleted: root.screen = screen

            Surface {
                anchors.fill: parent
                context: lockContext //qmllint disable incompatible-type
                targetScreen: lockSurface.screen
                lockStatus: lockO.locked

                onExitFinished: {
                    lockContext.currentText = "";
                    lockO.locked = false;
                }
            }
        }
    }

    Context {
        id: lockContext
    }
}
