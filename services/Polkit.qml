pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Polkit

Singleton {
    id: root

    readonly property alias flow: polkitAgent.flow
    readonly property alias active: polkitAgent.isActive

    function cancel() {
        root.flow.cancelAuthenticationRequest();
    }

    PolkitAgent {
        id: polkitAgent
    }
}
