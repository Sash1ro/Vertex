pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

PopupWindow {
    id: root

    property string text: ""
    property Item anchorItem: null
    property bool active: false

    property string position: "bottom"
    readonly property bool _top: position === "top"

    property bool followCursor: false
    property real cursorX: 0

    property int delay: 500
    property int timeout: -1
    property int switchGrace: 120
    property real padding: Utils.s(8)
    property real yOffset: Utils.s(6)
    property real edgeMargin: Utils.s(4)

    property int animDuration: 180
    property int moveDuration: 220
    property int contentDuration: 200
    property real slideDistance: Utils.s(6)
    property real startScale: 0.94
    property real contentScale: 0.92

    readonly property real _gap: yOffset - slideDistance
    readonly property bool _wanted: (active || hover.hovered) && text !== ""

    property bool _isOpen: false

    property Item _item: null
    property real _itemX: 0
    property real _animX: 0
    property bool _animateX: false

    readonly property real _hostW: _item && _item.Window.width > 0 ? _item.Window.width : _targetW
    readonly property real _winW: Math.max(_hostW, _targetW + edgeMargin * 2)
    readonly property real _winOffset: (_winW - _hostW) / 2
    property real _winH: 0

    property int _front: 0
    readonly property Item _frontLabel: _front === 0 ? textA : textB
    readonly property Item _backLabel: _front === 0 ? textB : textA
    readonly property real _targetW: Math.ceil((_frontLabel.implicitWidth + padding * 2) / 2) * 2
    readonly property real _targetH: Math.ceil(_frontLabel.implicitHeight + padding * 2)

    property real _slide: _isOpen ? slideDistance : 0

    function _sync(animate) {
        if (!root.anchorItem)
            return;
        const sameWindow = root._item && root._item.Window.window === root.anchorItem.Window.window;
        const p = root.anchorItem.mapToItem(null, 0, 0);
        root._animateX = animate && sameWindow;
        root._item = root.anchorItem;
        root._itemX = p.x;
        root._animX = p.x + (root.followCursor ? root.cursorX : root.anchorItem.width / 2);
        if (!sameWindow)
            root.anchor.updateAnchor();
    }

    function _open(animate) {
        delayTimer.stop();
        hideTimer.stop();
        root._sync(animate);
        root._isOpen = true;
        if (root.timeout > 0)
            timeoutTimer.restart();
    }

    function _close() {
        delayTimer.stop();
        timeoutTimer.stop();
        hideTimer.stop();
        root._isOpen = false;
    }

    function _update() {
        if (root._wanted) {
            hideTimer.stop();
            if (root._isOpen) {
                root._applyText();
                if (root.timeout > 0)
                    timeoutTimer.restart();
            } else if (root.visible) {
                root._open(true);
                root._applyText();
            } else {
                root._applyText();
                if (root.delay <= 0)
                    root._open(false);
                else if (!delayTimer.running)
                    delayTimer.start();
            }
        } else {
            delayTimer.stop();
            if (root._isOpen)
                hideTimer.restart();
        }
    }

    function _applyText() {
        const t = root.text;
        if (t === "")
            return;

        if (!root._isOpen) {
            crossfade.stop();
            textA.text = t;
            textA.opacity = 1;
            textA.scale = 1;
            textB.text = "";
            textB.opacity = 0;
            textB.scale = root.contentScale;
            root._front = 0;
            return;
        }

        if (root._frontLabel.text === t)
            return;

        const incoming = root._backLabel;
        const outgoing = root._frontLabel;

        crossfade.stop();

        if (incoming.text !== t) {
            incoming.opacity = 0;
            incoming.scale = root.contentScale;
            incoming.text = t;
        }

        inFade.target = incoming;
        inScale.target = incoming;
        outFade.target = outgoing;
        outScale.target = outgoing;

        root._front = 1 - root._front;
        crossfade.start();
    }

    visible: _isOpen || bg.opacity > 0
    color: "transparent"
    mask: Region {}

    implicitWidth: Math.ceil(root._winW)
    implicitHeight: root._winH + root.slideDistance

    Component.onCompleted: {
        root._applyText();
        root._winH = root._targetH;
    }

    onActiveChanged: Qt.callLater(root._update)
    onTextChanged: Qt.callLater(root._update)

    on_TargetHChanged: {
        if (!root.visible || root._targetH > root._winH)
            root._winH = root._targetH;
    }

    onVisibleChanged: {
        if (!root.visible)
            root._winH = root._targetH;
    }

    onAnchorItemChanged: {
        if (!root.anchorItem) {
            root._close();
            return;
        }
        if (root._isOpen) {
            root._sync(true);
            if (root.timeout > 0)
                timeoutTimer.restart();
        }
    }

    onCursorXChanged: if (root._isOpen && root.followCursor)
        root._sync(false)
    onImplicitWidthChanged: if (root.visible)
        root.anchor.updateAnchor()
    onImplicitHeightChanged: if (root.visible)
        root.anchor.updateAnchor()
    onPositionChanged: if (root.visible)
        root.anchor.updateAnchor()

    Behavior on _animX {
        enabled: root._animateX

        NumberAnimation {
            duration: root.moveDuration
            easing.type: Easing.OutCubic
        }
    }

    Behavior on _slide {
        NumberAnimation {
            duration: root._isOpen ? root.animDuration : root.animDuration * 0.7
            easing.type: root._isOpen ? Easing.OutCubic : Easing.InCubic
        }
    }

    anchor {
        item: root._item
        edges: root._top ? Edges.Top : Edges.Bottom
        gravity: root._top ? Edges.Top : Edges.Bottom
        adjustment: PopupAdjustment.Flip
        rect.x: -root._itemX
        rect.width: Math.max(1, Math.round(root._hostW))
        rect.y: root._top ? -root._gap : 0
        rect.height: root._item ? root._item.height + root._gap : 1
    }

    Timer {
        id: delayTimer

        interval: root.delay
        repeat: false
        onTriggered: {
            if (root._wanted)
                root._open(false);
        }
    }

    Timer {
        id: hideTimer

        interval: Math.max(1, root.switchGrace)
        repeat: false
        onTriggered: {
            if (!root._wanted)
                root._close();
        }
    }

    Timer {
        id: timeoutTimer

        interval: Math.max(1, root.timeout)
        repeat: false
        onTriggered: root._close()
    }

    ParallelAnimation {
        id: crossfade

        NumberAnimation {
            id: inFade

            property: "opacity"
            to: 1
            duration: root.contentDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            id: inScale

            property: "scale"
            to: 1
            duration: root.contentDuration
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            id: outFade

            property: "opacity"
            to: 0
            duration: root.contentDuration * 0.6
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            id: outScale

            property: "scale"
            to: root.contentScale
            duration: root.contentDuration * 0.6
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        id: bg

        width: root._targetW
        height: root._targetH
        x: {
            const center = root._animX + root._winOffset;
            const minX = root.edgeMargin;
            const maxX = parent.width - width - root.edgeMargin;
            return Math.round(Math.max(minX, Math.min(maxX, center - width / 2)));
        }
        y: root._top ? parent.height - height - root._slide : root._slide

        radius: Utils.s(Tokens.radius.small)
        color: Qt.alpha(Colors.getBg(), 0.65)
        border.color: Qt.alpha(Colors.outline_variant, 0.7)
        border.width: 1

        opacity: root._isOpen ? 1.0 : 0.0
        scale: root._isOpen ? 1.0 : root.startScale
        transformOrigin: root._top ? Item.Bottom : Item.Top

        HoverHandler {
            id: hover
        }

        Behavior on width {
            enabled: root._isOpen

            NumberAnimation {
                duration: root.contentDuration
                easing.type: Easing.OutCubic
            }
        }

        Behavior on height {
            enabled: root._isOpen

            NumberAnimation {
                duration: root.contentDuration
                easing.type: Easing.OutCubic
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: root._isOpen ? root.animDuration : root.animDuration * 0.7
                easing.type: root._isOpen ? Easing.OutCubic : Easing.InCubic
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: root._isOpen ? root.animDuration : root.animDuration * 0.7
                easing.type: root._isOpen ? Easing.OutBack : Easing.InCubic
                easing.overshoot: 1.2
            }
        }

        Item {
            anchors.fill: parent
            anchors.margins: bg.border.width
            clip: true

            SText {
                id: textA

                anchors.centerIn: parent
                size: Tokens.fontSize.medium //qmllint disable missing-property
                opacity: 1
            }

            SText {
                id: textB

                anchors.centerIn: parent
                size: Tokens.fontSize.medium //qmllint disable missing-property
                opacity: 0
                scale: root.contentScale
            }
        }
    }
}
