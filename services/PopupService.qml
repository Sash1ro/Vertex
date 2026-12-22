pragma Singleton

import QtQuick
import Quickshell
import qs.enums

Singleton {
    id: root

    property bool open: false
    property int current: PopupId.None
    property Item anchor: null
    property string screenName: ""
    property var payload: null

    signal shown

    function show(id: int, item: Item, screen: ShellScreen, data): void {
        const newScreen = screen?.name ?? "";
        if (open && screenName !== newScreen)
            open = false;

        anchor = item;
        current = id;
        payload = data ?? null;
        screenName = newScreen;
        open = true;
        shown();
    }

    function close(): void {
        open = false;
        current = PopupId.None;
    }

    function toggle(id: int, item: Item, screen: ShellScreen, data): void {
        if (open && current === id && anchor === item && screenName === (screen?.name ?? ""))
            close();
        else
            show(id, item, screen, data);
    }

    function isOpen(id: int): bool {
        return (open && current === id);
    }

    function requestClose(): void {
        root.close();
    }

    Timer {
        id: closeTimer

        interval: 1
        onTriggered: root.close()
    }
}
