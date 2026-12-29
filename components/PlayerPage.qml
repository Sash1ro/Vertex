pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.animations
import qs.config
import qs.services
import Quickshell.Services.Mpris

Item {
    id: page

    required property MprisPlayer modelData
    required property int index

    property bool active: true
    property int currentIndex: 0
    property real baseWidth: Utils.s(250)
    property real lyricWidth: Utils.s(400)
    readonly property real layoutSpacing: Utils.s(Tokens.spacing.normal) //qmllint disable missing-property
    property real pageWidth: baseWidth + (lyricOpen ? lyricWidth + layoutSpacing : 0)
    property bool showThumbnail: false
    property bool lyricOpen: false

    readonly property DesktopEntry app: Apps.getEntry(modelData.desktopEntry)
    readonly property string icon: app ? Apps.getIcon(app) : Apps.getIcon(Media.getBusId(modelData))

    readonly property string songTitle: modelData.trackTitle ?? ""
    readonly property string songArtist: modelData.trackArtist ?? ""
    readonly property string songArt: modelData.trackArtUrl ?? ""
    readonly property double songDuration: modelData.length ?? 0.0

    property real currentPos: modelData.position

    readonly property real displayPosition: songSlider.pressed ? songSlider.value * songDuration : currentPos
    readonly property bool isCurrentPage: currentIndex === index
    readonly property bool playing: !(modelData.playbackState === MprisPlaybackState.Stopped)
    readonly property bool isPlayingNow: modelData.playbackState === MprisPlaybackState.Playing
    readonly property bool shouldBeLoaded: page.visible && page.active
    readonly property bool shouldBeShown: playing && !songSlider.pressed && shouldBeLoaded

    signal lyricToggled

    function seekTo(pos: real): void {
        currentPos = pos;
        Media.seek(pos, modelData);
    }

    function refreshPosition(): void {
        page.modelData.positionChanged();
        if (!songSlider.pressed)
            page.currentPos = page.modelData.position;
    }

    implicitWidth: pageWidth
    implicitHeight: baseLayout.implicitHeight

    Timer {
        interval: page.lyricOpen ? 100 : 500
        repeat: true
        running: page.shouldBeShown && page.isPlayingNow
        onTriggered: page.refreshPosition()
    }

    Connections {
        function onPositionChanged() {
            if (!songSlider.pressed)
                page.currentPos = page.modelData.position;
        }
        function onTrackTitleChanged() {
            page.currentPos = 0;
        }
        function onPlaybackStateChanged() {
            page.refreshPosition();
        }

        target: page.modelData
        enabled: page.shouldBeLoaded
    }

    RowLayout {
        id: mainLayout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: page.layoutSpacing

        ColumnLayout {
            id: baseLayout

            Layout.preferredWidth: page.baseWidth
            Layout.maximumWidth: page.baseWidth
            Layout.fillHeight: true
            spacing: page.layoutSpacing

            LoadedImage {
                Layout.fillWidth: true
                Layout.preferredHeight: page.baseWidth
                active: visible && page.isCurrentPage && page.shouldBeLoaded
                fallbackIcon: page.playing ? "equalizer" : "sentiment_stressed"
                radius: Utils.s(Tokens.radius.small) //qmllint disable missing-property
                source: page.songArt
            }

            RowLayout {
                Layout.preferredWidth: baseLayout.width

                RowLayout {
                    Layout.fillWidth: true

                    LoadedImage {
                        visible: page.showThumbnail
                        active: page.showThumbnail && page.shouldBeLoaded
                        Layout.preferredWidth: height
                        Layout.fillHeight: true
                        fallbackIcon: page.playing ? "equalizer" : "sentiment_stressed"
                        radius: Utils.s(Tokens.radius.small) //qmllint disable missing-property
                        source: page.songArt
                    }

                    ColumnLayout {
                        spacing: Utils.s(2)
                        Layout.fillWidth: true

                        SText {
                            Layout.maximumWidth: Math.ceil(baseLayout.width * 0.7)
                            text: page.playing ? page.songTitle : qsTr("Nothing is playing")
                        }
                        SText {
                            alt: true
                            Layout.maximumWidth: Math.ceil(baseLayout.width * 0.7)
                            text: page.playing ? page.songArtist : qsTr("Choose a song!")
                        }
                    }
                }

                IconImageButton {
                    icon: page.icon
                    visible: page.shouldBeLoaded
                    Layout.alignment: Qt.AlignRight
                    iconSize: Utils.s(Tokens.iconSize.big) //qmllint disable missing-property
                    onLeftClicked: Media.focus(page.modelData)
                }
            }

            Column {
                spacing: Utils.s(2)

                SSlider {
                    id: songSlider

                    anchors.horizontalCenter: parent.horizontalCenter
                    width: baseLayout.width
                    enabled: page.modelData.canSeek && page.songDuration > 0
                    value: page.songDuration > 0 ? Math.min(1, Math.max(0, page.currentPos / page.songDuration)) : 0

                    onPressedChanged: {
                        Media.seeking = pressed;
                        if (!pressed)
                            page.seekTo(value * page.songDuration);
                    }
                }

                RowLayout {
                    width: baseLayout.width

                    SText {
                        alt: true
                        Layout.alignment: Qt.AlignLeft
                        Layout.fillWidth: true
                        visible: text !== ""
                        size: Tokens.fontSize.small //qmllint disable missing-property
                        text: Utils.formatTime(page.displayPosition)
                    }
                    SText {
                        alt: true
                        Layout.alignment: Qt.AlignRight
                        visible: text !== ""
                        size: Tokens.fontSize.small //qmllint disable missing-property
                        text: Utils.formatTime(page.songDuration)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignBottom
                spacing: Utils.s(Tokens.spacing.verySmall) //qmllint disable missing-property

                Item {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: lyricB.implicitHeight

                    IconButton {
                        id: lyricB

                        icon: "lyrics"
                        opacity: page.lyricOpen ? 1 : 0.6
                        onLeftClicked: page.lyricToggled()
                    }
                }

                Row {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    IconButton {
                        icon: "skip_previous"
                        enabled: page.modelData.canGoPrevious
                        iconSize: Tokens.iconSize.xl //qmllint disable missing-property
                        onLeftClicked: Media.previous(page.modelData)
                    }
                    IconButton {
                        icon: Media.getPlayIcon(page.modelData)
                        enabled: page.modelData.canTogglePlaying
                        fill: true
                        iconSize: Tokens.iconSize.xl //qmllint disable missing-property
                        onLeftClicked: Media.playPause(page.modelData)
                    }
                    IconButton {
                        icon: "skip_next"
                        enabled: page.modelData.canGoNext
                        iconSize: Tokens.iconSize.xl //qmllint disable missing-property
                        onLeftClicked: Media.next(page.modelData)
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: rightRow.implicitHeight

                    Row {
                        id: rightRow

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        IconButton {
                            icon: "shuffle"
                            visible: page.modelData.shuffleSupported
                            opacity: page.modelData.shuffle ? 1 : 0.4
                            onLeftClicked: Media.toggleShuffle(page.modelData)
                        }
                        IconButton {
                            icon: page.modelData.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                            visible: page.modelData.loopSupported
                            opacity: page.modelData.loopState === MprisLoopState.None ? 0.4 : 1
                            onLeftClicked: Media.toggleLoop(page.modelData)
                        }
                    }
                }
            }
        }

        Item {
            id: lyricPage

            readonly property bool wantsLyrics: page.lyricOpen && page.isCurrentPage && page.shouldBeLoaded
            readonly property string trackKey: page.songTitle + "|" + page.songArtist

            visible: page.lyricOpen
            implicitWidth: page.lyricWidth
            Layout.preferredWidth: page.lyricWidth
            Layout.minimumWidth: page.lyricWidth
            Layout.fillHeight: true

            onWantsLyricsChanged: {
                if (wantsLyrics) {
                    page.refreshPosition();
                    lyricsTimer.restart();
                } else {
                    lyricsTimer.stop();
                }
            }
            onTrackKeyChanged: if (wantsLyrics)
                lyricsTimer.restart()
            Component.onCompleted: {
                if (wantsLyrics)
                    lyricsTimer.restart();
            }

            LyricsView {
                anchors.fill: parent
                active: lyricPage.wantsLyrics
                position: page.displayPosition
                canSeek: page.modelData.canSeek
                onSeekRequested: pos => page.seekTo(pos)
            }

            Timer {
                id: lyricsTimer

                interval: 300
                onTriggered: if (lyricPage.wantsLyrics)
                    Lyrics.fetch(page.songTitle, page.songArtist, page.songDuration)
            }
        }
    }
}
