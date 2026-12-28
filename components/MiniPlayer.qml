pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services

MediaBase {
    id: root

    property bool showLyricsButton: false

    signal lyricsRequested

    pageWidth: Utils.s(250)
    mediaColorGrad: true

    pageDelegate: PlayerPage {
        id: page

        active: root.active
        currentIndex: root.currentIndex
        pageWidth: root.pageWidth

        topContent: LoadedImage {
            anchors.fill: parent
            active: visible && page.isCurrentPage && page.shouldBeLoaded
            fallbackIcon: page.playing ? "equalizer" : "sentiment_stressed"
            radius: Utils.s(Tokens.radius.small) //qmllint disable missing-property
            source: page.songArt
        }

        leftActions: IconButton {
            visible: root.showLyricsButton
            icon: "queue_music"
            onLeftClicked: root.lyricsRequested()
        }
    }
}
