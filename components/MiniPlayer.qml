pragma ComponentBehavior: Bound

import QtQuick
import qs.services

MediaBase {
    id: root

    pageWidth: Utils.s(250)
    mediaColorGrad: true
    supportsLyrics: true

    pageDelegate: PlayerPage {
        active: root.active
        currentIndex: root.currentIndex
        baseWidth: root.pageWidth
        lyricWidth: root.lyricWidth
        lyricOpen: root.lyricOpen
        onLyricToggled: root.lyricOpen = !root.lyricOpen
    }
}
