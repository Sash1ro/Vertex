pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.enums

Item {
    id: root

    property alias source: img.source
    property alias status: img.status
    property size targetSize
    property int transition: WallpaperTransition.Curtain
    property real progress: 0

    readonly property real w: targetSize.width
    readonly property real h: targetSize.height

    readonly property bool isFade: transition === WallpaperTransition.Fade
    readonly property bool isZoom: transition === WallpaperTransition.Zoom
    readonly property bool isSlide: transition === WallpaperTransition.Slide
    readonly property bool isWipe: transition === WallpaperTransition.Wipe
    readonly property bool isBlur: transition === WallpaperTransition.Blur
    readonly property bool isCurtain: transition === WallpaperTransition.Curtain
    readonly property bool isSlideUp: transition === WallpaperTransition.SlideUp
    readonly property bool isWipeDown: transition === WallpaperTransition.WipeDown
    readonly property bool isSplit: transition === WallpaperTransition.Split
    readonly property bool isIris: transition === WallpaperTransition.Iris
    readonly property bool isDiamond: transition === WallpaperTransition.Diamond
    readonly property bool isDiagonal: transition === WallpaperTransition.Diagonal
    readonly property bool isFlip: transition === WallpaperTransition.Flip
    readonly property bool isDrop: transition === WallpaperTransition.Drop
    readonly property bool isPop: transition === WallpaperTransition.Pop
    readonly property bool isExposure: transition === WallpaperTransition.Exposure

    readonly property bool irisActive: isIris && progress > 0 && progress < 1
    readonly property bool diamondActive: isDiamond && progress > 0 && progress < 1
    readonly property bool diagonalActive: isDiagonal && progress > 0 && progress < 1

    signal loaded
    signal shown

    function show(type: int): void {
        if (type !== undefined)
            transition = type;

        switch (transition) {
        case WallpaperTransition.Fade:
            anim.duration = 700;
            anim.easing.type = Easing.InOutQuad;
            break;
        case WallpaperTransition.Zoom:
            anim.duration = 900;
            anim.easing.type = Easing.OutCubic;
            break;
        case WallpaperTransition.Slide:
        case WallpaperTransition.SlideUp:
            anim.duration = 700;
            anim.easing.type = Easing.OutCubic;
            break;
        case WallpaperTransition.Wipe:
        case WallpaperTransition.WipeDown:
            anim.duration = 800;
            anim.easing.type = Easing.InOutCubic;
            break;
        case WallpaperTransition.Blur:
            anim.duration = 900;
            anim.easing.type = Easing.OutQuad;
            break;
        case WallpaperTransition.Curtain:
        case WallpaperTransition.Split:
            anim.duration = 850;
            anim.easing.type = Easing.InOutCubic;
            break;
        case WallpaperTransition.Iris:
        case WallpaperTransition.Diamond:
            anim.duration = 900;
            anim.easing.type = Easing.InOutCubic;
            break;
        case WallpaperTransition.Diagonal:
            anim.duration = 900;
            anim.easing.type = Easing.InOutQuad;
            break;
        case WallpaperTransition.Flip:
            anim.duration = 800;
            anim.easing.type = Easing.OutCubic;
            break;
        case WallpaperTransition.Drop:
            anim.duration = 1000;
            anim.easing.type = Easing.OutBounce;
            break;
        case WallpaperTransition.Pop:
            anim.duration = 650;
            anim.easing.type = Easing.OutBack;
            break;
        case WallpaperTransition.Exposure:
            anim.duration = 900;
            anim.easing.type = Easing.OutQuad;
            break;
        default:
            anim.duration = 700;
            anim.easing.type = Easing.InOutQuad;
            break;
        }
        anim.restart();
    }

    function finish(): void {
        anim.stop();
        progress = 1;
    }

    function hide(): void {
        anim.stop();
        progress = 0;
    }

    width: (isWipe || isCurtain) ? w * progress : w
    height: (isWipeDown || isSplit) ? h * progress : h
    x: isSlide ? (1 - progress) * w : isCurtain ? (w - width) * 0.5 : 0
    y: isSlideUp ? (1 - progress) * h : isDrop ? -(1 - progress) * h : isSplit ? (h - height) * 0.5 : 0
    clip: isWipe || isCurtain || isWipeDown || isSplit
    visible: progress > 0
    opacity: (isFade || isZoom || isBlur) ? progress : isPop ? Math.min(1, progress * 3) : isExposure ? Math.min(1, progress * 2.5) : 1
    scale: isZoom ? 1.08 - 0.08 * progress : isBlur ? 1.05 - 0.05 * progress : isPop ? 0.85 + 0.15 * progress : 1
    transformOrigin: Item.Center

    transform: Rotation {
        origin.x: root.width / 2
        origin.y: root.height / 2

        angle: root.isFlip ? -90 * (1 - root.progress) : 0

        axis {
            x: 0
            y: 1
            z: 0
        }
    }

    layer.enabled: isBlur && progress > 0 && progress < 1
    layer.effect: MultiEffect {
        blurEnabled: true
        blurMax: 48
        blur: 1 - root.progress
    }

    Image {
        id: img

        x: root.isCurtain ? -root.x : 0
        y: root.isSplit ? -root.y : 0
        width: root.w
        height: root.h
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: root.targetSize

        onStatusChanged: {
            if (status === Image.Ready)
                root.loaded();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "white"
        visible: root.isExposure && root.progress < 1
        opacity: 1 - root.progress
    }

    Item {
        id: irisOuter

        readonly property real d: Math.sqrt(root.w * root.w + root.h * root.h) * root.progress

        visible: root.irisActive
        width: d
        height: d
        x: (root.w - d) / 2
        y: (root.h - d) / 2
        clip: true

        Item {
            anchors.fill: parent
            rotation: 15
            clip: true

            Item {
                anchors.fill: parent
                rotation: 15
                clip: true

                Item {
                    anchors.fill: parent
                    rotation: 15
                    clip: true

                    Item {
                        anchors.fill: parent
                        rotation: 15
                        clip: true

                        Item {
                            anchors.fill: parent
                            rotation: 15
                            clip: true

                            Item {
                                anchors.fill: parent
                                rotation: -75

                                ShaderEffectSource {
                                    x: -irisOuter.x
                                    y: -irisOuter.y
                                    width: root.w
                                    height: root.h
                                    sourceItem: img
                                    hideSource: root.irisActive
                                    live: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        id: diamondFrame

        readonly property real side: (root.w + root.h) / Math.SQRT2 * root.progress

        visible: root.diamondActive
        width: side
        height: side
        x: (root.w - side) / 2
        y: (root.h - side) / 2
        rotation: 45
        clip: true

        Item {
            anchors.fill: parent
            rotation: -45

            ShaderEffectSource {
                x: -diamondFrame.x
                y: -diamondFrame.y
                width: root.w
                height: root.h
                sourceItem: img
                hideSource: root.diamondActive
                live: true
            }
        }
    }

    Item {
        id: diagFrame

        readonly property real big: 2 * (root.w + root.h)
        readonly property real edge: root.progress * (root.w + root.h) / Math.SQRT2
        readonly property real centerU: edge - big / 2
        readonly property real c: centerU / Math.SQRT2

        visible: root.diagonalActive
        width: big
        height: big
        x: c - big / 2
        y: c - big / 2
        rotation: 45
        clip: true

        Item {
            anchors.fill: parent
            rotation: -45

            ShaderEffectSource {
                x: -diagFrame.x
                y: -diagFrame.y
                width: root.w
                height: root.h
                sourceItem: img
                hideSource: root.diagonalActive
                live: true
            }
        }
    }

    NumberAnimation {
        id: anim

        target: root
        property: "progress"
        from: 0
        to: 1
        onFinished: root.shown()
    }
}
