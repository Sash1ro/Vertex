pragma ComponentBehavior: Bound

import QtQuick
import qs.animations
import qs.components
import qs.config
import qs.services

Item {
    id: root

    required property bool active
    required property real position
    property bool canSeek: true
    property real fontSize: Tokens.fontSize.huge //qmllint disable missing-property

    // Tuning
    property real anchorRatio: 0.4
    property real inactiveRatio: 0.88
    property int resumeDelay: 2500
    property real introThreshold: 1.5

    readonly property bool synced: Lyrics.lines.length > 0
    readonly property string status: Lyrics.loading ? "fetching lyrics" : Lyrics.error

    readonly property bool hasIntro: synced && Lyrics.lines[0].t > introThreshold
    readonly property int offset: hasIntro ? 1 : 0
    readonly property var entries: {
        if (!synced)
            return Lyrics.plainLyrics.split("\n");
        if (hasIntro)
            return [
                {
                    t: 0,
                    text: "",
                    intro: true
                }
            ].concat(Lyrics.lines);
        return Lyrics.lines;
    }

    readonly property int lyricIndex: {
        if (!active || !synced)
            return -1;
        const i = Lyrics.indexAt(position);
        if (i < 0)
            return hasIntro ? 0 : -1;
        return i + offset;
    }

    signal seekRequested(real position)

    onLyricIndexChanged: lyricList.follow(true)
    onActiveChanged: Qt.callLater(() => lyricList.follow(false))

    Row {
        id: statusRow

        anchors.centerIn: parent
        spacing: Utils.s(Tokens.spacing.medium) //qmllint disable missing-property
        opacity: root.status !== "" && root.active ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            Fade {}
        }

        TextIcon {
            id: statusIcon

            anchors.verticalCenter: parent.verticalCenter
            size: Tokens.iconSize.big //qmllint disable missing-property
            text: Lyrics.loading ? "hourglass_top" : "search_off"

            Loading {
                target: statusIcon
                running: Lyrics.loading && root.active
            }
        }

        SText {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr(root.status)
            size: Tokens.fontSize.big //qmllint disable missing-property
        }
    }

    ListView {
        id: lyricList

        property bool userScrolling: false

        function targetFor(i: int): real {
            const idx = Math.max(0, Math.min(i, count - 1));
            const saved = contentY;
            positionViewAtIndex(idx, ListView.Beginning); // make sure the delegate exists
            const item = itemAtIndex(idx);
            contentY = saved;
            if (!item)
                return saved;
            return item.y + item.height / 2 - height * root.anchorRatio;
        }

        function follow(animate: bool) {
            if (!root.synced || userScrolling || count === 0 || height <= 0)
                return;
            const dest = targetFor(root.lyricIndex);
            scrollAnim.stop();
            if (!animate || !root.active || Math.abs(dest - contentY) > height * 1.5) {
                contentY = dest;
            } else {
                scrollAnim.to = dest;
                scrollAnim.start();
            }
        }

        anchors.fill: parent
        clip: true
        opacity: root.status === "" && root.active ? 1 : 0
        visible: opacity > 0
        spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

        model: root.entries
        interactive: true
        boundsBehavior: Flickable.StopAtBounds
        highlightRangeMode: ListView.NoHighlightRange
        cacheBuffer: height * 2

        topMargin: root.synced ? height * root.anchorRatio : 0
        bottomMargin: root.synced ? height * (1 - root.anchorRatio) : 0

        onModelChanged: {
            userScrolling = false;
            resumeTimer.stop();
            if (root.synced)
                Qt.callLater(() => follow(false));
            else
                Qt.callLater(positionViewAtBeginning);
        }
        onHeightChanged: Qt.callLater(() => follow(false))

        onMovementStarted: {
            scrollAnim.stop();
            userScrolling = true;
            resumeTimer.stop();
        }
        onMovementEnded: resumeTimer.restart()

        delegate: Item {
            id: line

            required property var modelData
            required property int index

            readonly property string lineText: root.synced ? (modelData.text ?? "") : modelData
            readonly property bool isGap: root.synced && lineText.trim() === ""
            readonly property bool isCurrent: root.synced && index === root.lyricIndex
            readonly property bool isPast: root.synced && root.lyricIndex >= 0 && index < root.lyricIndex
            readonly property int dist: Math.abs(index - root.lyricIndex)

            readonly property real gapProgress: {
                if (!isGap)
                    return 0;
                if (isPast)
                    return 1;
                if (!isCurrent)
                    return 0;
                const start = modelData.t;
                const next = index + 1 < root.entries.length ? root.entries[index + 1].t : start + 5;
                const p = (root.position - start) / Math.max(0.1, next - start);
                return Math.max(0, Math.min(1, p));
            }

            width: ListView.view.width
            height: (isGap ? dots.height : sizer.implicitHeight) + Utils.s(14)

            opacity: {
                if (!root.synced)
                    return 0.9;
                if (isCurrent)
                    return 1;
                if (hover.hovered && root.canSeek)
                    return 0.8;
                return isPast ? Math.max(0.1, 0.32 - dist * 0.07) : Math.max(0.15, 0.5 - dist * 0.1);
            }

            Behavior on opacity {
                Fade {}
            }

            SText {
                id: sizer

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Utils.s(8)
                anchors.rightMargin: Utils.s(8)
                wrapMode: Text.WordWrap
                text: line.lineText
                size: root.fontSize
                opacity: 0
                visible: !line.isGap
            }

            SText {
                id: txt

                visible: !line.isGap
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Utils.s(8)
                anchors.rightMargin: Utils.s(8)
                wrapMode: Text.WordWrap
                text: line.lineText
                color: Colors.on_surface
                size: !root.synced || line.isCurrent ? root.fontSize : root.fontSize * root.inactiveRatio

                transform: Translate {
                    x: line.isCurrent ? Utils.s(6) : 0

                    Behavior on x {
                        NumberAnimation {
                            duration: 350
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Behavior on size {
                    Settle {}
                }
            }

            Row {
                id: dots

                property real pulse: 0
                readonly property real dotSize: root.fontSize * 0.42

                visible: line.isGap
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Utils.s(8) + (line.isCurrent ? Utils.s(6) : 0)
                spacing: dotSize * 0.6
                height: dotSize * 1.6

                Behavior on anchors.leftMargin {
                    NumberAnimation {
                        duration: 350
                        easing.type: Easing.OutCubic
                    }
                }

                Repeater {
                    model: 3

                    delegate: Rectangle {
                        id: dot

                        required property int index
                        readonly property real fill: Math.max(0, Math.min(1, line.gapProgress * 3 - index))

                        anchors.verticalCenter: dots.verticalCenter
                        width: dots.dotSize
                        height: dots.dotSize
                        radius: width / 2
                        color: Colors.on_surface
                        opacity: 0.25 + 0.75 * fill
                        scale: line.isCurrent ? 0.85 + 0.15 * fill + 0.12 * dots.pulse : 0.85

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 200
                            }
                        }
                        Behavior on scale {
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }

            HoverHandler {
                id: hover

                enabled: root.synced && root.canSeek
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                enabled: root.synced && root.canSeek
                onTapped: {
                    resumeTimer.stop();
                    lyricList.userScrolling = false;
                    root.seekRequested(line.modelData.t);
                }
            }
        }

        Timer {
            id: resumeTimer

            interval: root.resumeDelay
            onTriggered: {
                lyricList.userScrolling = false;
                lyricList.follow(true);
            }
        }

        Behavior on opacity {
            Fade {}
        }

        NumberAnimation {
            id: scrollAnim

            target: lyricList
            property: "contentY"
            duration: 600
            easing.type: Easing.OutCubic
        }
    }
}
