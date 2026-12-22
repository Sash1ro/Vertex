pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.animations
import qs.components
import qs.config
import qs.enums
import qs.services
import Quickshell.Services.Mpris

BarWidget {
    id: root

    readonly property MprisPlayer current: Media.currentPlayer ?? null
    readonly property bool noMedia: current === null
    readonly property string song: root.current?.trackTitle ?? ""
    readonly property string artist: root.current?.trackArtist ?? ""
    readonly property string art: root.current?.trackArtUrl ?? ""

    property int layout: Widget.Default

    property string shownSong: ""
    property string shownArtist: ""
    property string shownArt: ""

    function sync() {
        shownSong = song;
        shownArtist = artist;
        shownArt = art;
    }

    function syncCava(): void {
        Cava.setActive("music-bar", root.visible && root.layout === Widget.Visualizer);
    }

    visible: !noMedia

    implicitWidth: Math.ceil(rlayout.implicitWidth + 4 * padding)
    hovered: area.containsMouse

    Component.onCompleted: {
        sync();
        syncCava();
    }
    onVisibleChanged: syncCava()
    onLayoutChanged: syncCava()

    onSongChanged: swap.restart()

    SwapTransition {
        id: swap

        drift: Utils.s(4)
        onCommit: root.sync()
    }

    SMArea {
        id: area

        onLeftClicked: if (!root.noMedia)
            PopupService.toggle(PopupId.Music, root, root.targetScreen)

        onPressed: mouse => root.pressed(mouse.x, mouse.y)
        onReleased: root.released()
        onCanceled: root.released()
    }

    RowLayout {
        id: rlayout

        anchors.left: parent.left
        anchors.leftMargin: 2 * root.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property
        opacity: swap.level
        transform: Translate {
            y: swap.offset //qmllint disable
        }

        LoadedImage {
            Layout.preferredHeight: Utils.s(Tokens.iconSize.big) //qmllint disable missing-property
            radius: Utils.s(4)
            source: root.shownArt
            fallbackIcon: root.noMedia ? "music_note" : "equalizer"
            showBackground: false
            fallbackIconSize: Tokens.iconSize.big //qmllint disable missing-property
        }

        CavaVisualizer {
            visible: root.layout === Widget.Visualizer
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignVCenter
            position: "center"
            Layout.preferredWidth: 30
        }

        SText {
            visible: !(root.layout === Widget.Visualizer)
            Layout.maximumWidth: Utils.s(Tokens.maxTextSize)
            text: root.shownSong !== "" ? root.shownSong : root.noMedia ? "No media" : "Unknown"
            color: Colors.on_surface
            elide: Text.ElideRight
        }

        SText {
            Layout.maximumWidth: Utils.s(Tokens.maxAltTextSize)
            text: root.shownArtist
            alt: true
            elide: Text.ElideRight
            visible: text !== "" && !(root.layout === Widget.Visualizer)
        }
    }

    Behavior on implicitWidth {
        Settle {}
    }
}
