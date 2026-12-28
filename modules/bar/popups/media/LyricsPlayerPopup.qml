pragma ComponentBehavior: Bound

import QtQuick
import qs.components

PopupContent {
    id: root

    padding: 0
    implicitWidth: player.implicitWidth
    implicitHeight: player.implicitHeight

    LyricsPlayer {
        id: player

        active: root.isOpen
        cavaOwner: "lyrics-popup"
    }
}
