pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.animations
import qs.config
import qs.services

Item {
    id: root

    property real pageWidth: Utils.s(250)
    property real lyricWidth: Utils.s(300)
    property real pageSpacing: Utils.s(Tokens.spacing.normal) //qmllint disable missing-property
    property real contentPadding: Utils.s(Tokens.spacing.normal) //qmllint disable missing-property
    property Component pageDelegate
    property bool supportsLyrics: false
    property bool lyricOpen: false
    property bool mediaColorGrad: false
    property bool showBackground: false
    property bool showBorder: false
    property real radius: 0
    property bool active: true
    property bool showIndicator: true

    readonly property real currentPageWidth: pageWidth + (supportsLyrics && lyricOpen ? lyricWidth + pageSpacing : 0)

    property string sourceImage: {
        const players = Media.getPlayers() ?? [];
        return players[layout.currentIndex]?.trackArtUrl ?? "";
    }

    readonly property alias currentIndex: layout.currentIndex

    implicitWidth: Math.ceil(layout.implicitWidth) + 2 * contentPadding
    implicitHeight: Math.ceil(layout.implicitHeight + (indic.visible ? indic.height : 0)) + 2 * contentPadding

    Item {
        visible: root.mediaColorGrad || root.showBackground
        anchors.fill: parent
        clip: true

        LoadedImage {
            id: bg

            visible: root.mediaColorGrad
            active: root.mediaColorGrad && root.active
            blur: 1.0
            blurMax: 64
            contentScale: 1.2
            radius: root.radius
            anchors.fill: parent
            source: root.sourceImage
            showBackground: false
            fallbackIcon: ""
        }

        Rectangle {
            visible: root.showBackground || bg.status === Image.Ready || bg.status === Image.Loading
            anchors.fill: parent
            radius: root.radius
            color: Colors.getBg()
        }
    }

    Rectangle {
        visible: root.showBorder
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha(Colors.outline_variant, 0.7)
    }

    SwipeView {
        id: layout

        readonly property Item activePage: count > 0 && currentIndex >= 0 ? (itemAt(currentIndex) ?? currentItem) : null

        function syncCurrentIndex(): void {
            const list = rep.model;
            if (!list || list.length === 0)
                return;
            const idx = list.indexOf(Media.currentPlayer);
            currentIndex = idx >= 0 ? idx : 0;
        }

        clip: true
        spacing: root.pageSpacing
        anchors.centerIn: parent
        implicitWidth: root.currentPageWidth
        implicitHeight: activePage ? activePage.implicitHeight : 0

        onCountChanged: syncCurrentIndex()
        Component.onCompleted: Qt.callLater(syncCurrentIndex)

        Connections {
            function onCurrentPlayerChanged(): void {
                Qt.callLater(layout.syncCurrentIndex);
            }

            target: Media
        }

        Repeater {
            id: rep

            model: Media.getPlayers() ?? []
            delegate: root.pageDelegate
        }

        Behavior on implicitWidth {
            Settle {}
        }
    }

    SPageIndicator {
        id: indic

        visible: root.showIndicator && length > 1
        current: layout.currentIndex
        length: layout.count
        anchors.top: parent.top
        anchors.topMargin: root.implicitHeight - root.contentPadding
        anchors.horizontalCenter: parent.horizontalCenter
        onClicked: i => layout.currentIndex = i
    }
}
