pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services

FocusScope {
    id: root

    property var slot: null

    readonly property bool isCurrent: slot?.isCurrent ?? false
    readonly property bool isOpen: slot?.isOpen ?? false
    readonly property bool isShown: slot?.isShown ?? false
    readonly property ShellScreen targetScreen: slot?.targetScreen ?? null
    readonly property var wrapper: slot?.wrapper ?? null

    property real padding: 0

    signal opened
    signal closed

    onIsOpenChanged: isOpen ? opened() : closed()

    focus: isCurrent
    onIsCurrentChanged: if (isCurrent)
        Qt.callLater(() => root.forceActiveFocus())

    Keys.onEscapePressed: event => {
        event.accepted = true;
        PopupService.requestClose();
    }

    focusPolicy: Qt.StrongFocus
}
