pragma ComponentBehavior: Bound

import QtQuick
import qs.services

MediaBase {
    id: root

    property string cavaOwner: "lyrics-player"

    function syncCava(): void {
        Cava.setActive(root.cavaOwner, root.active && root.visible);
    }

    pageWidth: Utils.s(450)
    Component.onCompleted: syncCava()
    onActiveChanged: syncCava()
    onVisibleChanged: syncCava()
    Component.onDestruction: Cava.setActive(root.cavaOwner, false)

    pageDelegate: PlayerPage {
        id: page

        readonly property bool wantsLyrics: page.active && isCurrentPage
        readonly property string trackKey: songTitle + "|" + songArtist

        active: root.active
        currentIndex: root.currentIndex
        pageWidth: root.pageWidth
        showThumbnail: true

        onWantsLyricsChanged: if (wantsLyrics)
            lyricsTimer.restart()
        onTrackKeyChanged: if (wantsLyrics)
            lyricsTimer.restart()
        Component.onCompleted: {
            if (wantsLyrics)
                lyricsTimer.restart();
        }

        topContent: [
            LyricsView {
                anchors.fill: parent
                active: page.isCurrentPage && page.shouldBeLoaded
                position: page.displayPosition
                canSeek: page.modelData.canSeek
                onSeekRequested: pos => page.seekTo(pos)
            },
            Timer {
                id: lyricsTimer

                interval: 300
                onTriggered: if (page.wantsLyrics)
                    Lyrics.fetch(page.songTitle, page.songArtist, page.songDuration)
            }
        ]

        leftActions: CavaVisualizer {
            width: 30
            position: "center"
        }
    }
}
