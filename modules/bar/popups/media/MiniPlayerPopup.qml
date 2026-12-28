pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.enums
import qs.services

PopupContent {
    id: root

    padding: 0
    implicitWidth: player.implicitWidth
    implicitHeight: player.implicitHeight

    MiniPlayer {
        id: player

        active: root.isShown
        showLyricsButton: true
        onLyricsRequested: PopupService.toggle(PopupId.Lyrics, null, root.targetScreen)
    }
}
