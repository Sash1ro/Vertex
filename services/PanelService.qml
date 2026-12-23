pragma Singleton

import QtQuick
import Quickshell
import qs.enums

Singleton {
    id: root

    property bool open: false
    property int current: PopupId.None
    property string screenName: ""
    property var payload: null

    property int closeGuardMs: 250
    property int lastClosedId: PopupId.None
    property string lastClosedScreen: ""
    property var lastClosedPayload: null
    property real lastClosedAt: 0

    function samePayload(a, b): bool {
        const x = a ?? null;
        const y = b ?? null;
        if (x === y)
            return true;
        try {
            return JSON.stringify(x) === JSON.stringify(y);
        } catch (e) {
            return false;
        }
    }

    function show(id: int, screen: ShellScreen, data): void {
        root.current = id;
        root.screenName = screen?.name ?? "";
        root.payload = data ?? null;
        root.open = true;
    }

    function toggle(id: int, screen: ShellScreen, data): void {
        const name = screen?.name ?? "";

        if (root.open && root.current === id && root.screenName === name && root.samePayload(data, root.payload)) {
            root.close();
            return;
        }

        if (!root.open && root.lastClosedId === id && root.lastClosedScreen === name && root.samePayload(data, root.lastClosedPayload) && Date.now() - root.lastClosedAt < root.closeGuardMs) {
            root.lastClosedAt = 0;
            return;
        }

        root.show(id, screen, data);
    }

    function close(): void {
        root.open = false;
        root.current = PopupId.None;
    }

    function requestClose(): void {
        if (!root.open)
            return;
        root.lastClosedId = root.current;
        root.lastClosedScreen = root.screenName;
        root.lastClosedPayload = root.payload;
        root.lastClosedAt = Date.now();
        root.close();
    }
}
