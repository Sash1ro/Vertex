pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.services

Item {
    id: root

    property color rippleColor: Colors.on_surface_variant
    property real pressedAlpha: 0.10
    property real hoverAlpha: 0.08
    property real focusAlpha: 0.10

    property real radius: parent && parent.radius !== undefined ? parent.radius : 0 //qmllint disable missing-property
    property bool borderless: false
    property real rippleRadius: -1
    property bool centered: false

    property bool hovered: false
    property bool focused: false

    property int expandDuration: 225
    property int fadeInDuration: 75
    property int fadeOutDuration: 150

    readonly property real effectiveRadius: Math.max(0, Math.min(radius, Math.min(width, height) / 2))
    readonly property bool useClip: !borderless && effectiveRadius <= 0.5
    readonly property bool useMask: !borderless && effectiveRadius > 0.5
    property int _nextWave: 0
    property WaveRect currentWave: null
    readonly property bool active: waveA.runningWave || waveB.runningWave

    function _endRadius(): real {
        if (rippleRadius > 0)
            return rippleRadius;
        const half = Math.hypot(width, height) / 2;
        return borderless ? half : half + 10;
    }

    function trigger(x, y): void {
        if (width <= 0 || height <= 0)
            return;

        if (currentWave)
            currentWave.release();

        const cx = width / 2;
        const cy = height / 2;
        const sx = (x === undefined || centered) ? cx : Math.max(0, Math.min(width, x));
        const sy = (y === undefined || centered) ? cy : Math.max(0, Math.min(height, y));

        const endR = _endRadius();
        const startR = Math.min(Math.max(width, height) * 0.3, endR);

        const wave = _nextWave === 0 ? waveA : waveB;
        _nextWave = 1 - _nextWave;
        currentWave = wave;
        wave.start(sx, sy, cx, cy, startR, endR);
    }

    function release(): void {
        if (currentWave) {
            currentWave.release();
            currentWave = null;
        }
    }

    function cancel(): void {
        currentWave = null;
        waveA.reset();
        waveB.reset();
    }

    anchors.fill: parent

    Rectangle {
        id: stateLayer

        readonly property real size: root.borderless ? root._endRadius() * 2 : 0

        x: root.borderless ? (root.width - size) / 2 : 0
        y: root.borderless ? (root.height - size) / 2 : 0
        width: root.borderless ? size : root.width
        height: root.borderless ? size : root.height
        radius: root.borderless ? size / 2 : root.effectiveRadius
        antialiasing: true
        color: root.rippleColor
        opacity: root.focused ? root.focusAlpha : root.hovered ? root.hoverAlpha : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: 150
                easing.type: Easing.Linear
            }
        }
    }

    Item {
        id: waveLayer

        anchors.fill: parent
        visible: root.active

        clip: root.useClip

        layer.enabled: root.useMask && root.active
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        WaveRect {
            id: waveA
        }

        WaveRect {
            id: waveB
        }
    }

    Item {
        id: mask

        anchors.fill: parent
        visible: false
        layer.enabled: root.useMask && root.active
        layer.smooth: true

        Rectangle {
            anchors.fill: parent
            radius: root.effectiveRadius
            antialiasing: true
            color: "white"
        }
    }

    component WaveRect: Rectangle {
        id: wave

        property real startX: 0
        property real startY: 0
        property real endX: 0
        property real endY: 0
        property real startRadius: 0
        property real endRadius: 0
        property real progress: 0

        property bool runningWave: false
        property bool expanded: false
        property bool released: false
        property bool exiting: false

        readonly property real centerX: startX + (endX - startX) * progress
        readonly property real centerY: startY + (endY - startY) * progress
        readonly property real currentRadius: startRadius + (endRadius - startRadius) * progress

        function start(sx: real, sy: real, ex: real, ey: real, sr: real, er: real): void {
            enterAnim.stop();
            exitAnim.stop();
            startX = sx;
            startY = sy;
            endX = ex;
            endY = ey;
            startRadius = sr;
            endRadius = er;
            progress = 0;
            opacity = 0;
            expanded = false;
            released = false;
            exiting = false;
            runningWave = true;
            enterAnim.start();
        }

        function release(): void {
            released = true;
            tryExit();
        }

        function tryExit(): void {
            if (exiting || !expanded || !released)
                return;
            exiting = true;
            exitAnim.start();
        }

        function reset(): void {
            enterAnim.stop();
            exitAnim.stop();
            runningWave = false;
            expanded = false;
            released = false;
            exiting = false;
            opacity = 0;
        }

        visible: runningWave
        x: centerX - endRadius
        y: centerY - endRadius
        width: endRadius * 2
        height: endRadius * 2
        radius: endRadius
        scale: endRadius > 0 ? currentRadius / endRadius : 0
        antialiasing: true
        color: root.rippleColor
        opacity: 0

        ParallelAnimation {
            id: enterAnim

            onFinished: {
                wave.expanded = true;
                wave.tryExit();
            }

            NumberAnimation {
                target: wave
                property: "progress"
                from: 0
                to: 1
                duration: root.expandDuration
                easing.type: Easing.Linear
            }
            NumberAnimation {
                target: wave
                property: "opacity"
                from: 0
                to: root.pressedAlpha
                duration: root.fadeInDuration
                easing.type: Easing.Linear
            }
        }

        NumberAnimation {
            id: exitAnim

            target: wave
            property: "opacity"
            to: 0
            duration: root.fadeOutDuration
            easing.type: Easing.Linear
            onFinished: wave.runningWave = false
        }
    }
}
