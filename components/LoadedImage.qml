pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.animations
import qs.config
import qs.services

Item {
    id: root

    //Source
    required property string source
    property bool active: true
    property bool animated: false
    property bool cache: false
    property bool crossfade: true
    property size sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
    property real contentScale: 1

    //Fallback placeholder
    property string fallbackIcon: "broken_image"
    property real fallbackIconSize: Tokens.iconSize.xxl //qmllint disable missing-property
    property bool showBackground: true

    //Visual effects
    property real radius: 0
    property real blur: 0          // 0.0 - 1.0
    property int blurMax: 64
    property color tint: "transparent"

    //Playback
    property bool paused: false
    property bool playing: true
    property int currentFrame: 0

    //state
    readonly property int status: loader.item ? loader.item.status : Image.Null //qmllint disable missing-property
    readonly property real progress: loader.item ? loader.item.progress : 0 //qmllint disable missing-property
    readonly property int frameCount: loader.item ? loader.item.frames : 1 //qmllint disable missing-property
    readonly property bool ready: loader.item ? loader.item.ready : false //qmllint disable missing-property

    readonly property bool _useMask: radius > 0
    readonly property bool _useBlur: blur > 0
    readonly property bool _useTint: tint.a > 0
    readonly property bool _useLayer: _useMask || _useBlur || _useTint
    readonly property bool _hasValidSize: sourceSize.width > 0 && sourceSize.height > 0
    readonly property bool _showPlaceholder: active && (_frontSource === "" || status === Image.Error)
    readonly property string _frontSource: _front === 0 ? _srcA : _srcB
    property string _srcA: ""
    property string _srcB: ""
    property int _front: 0
    property bool _armed: false

    function _setSlot(slot: int, src: string): void {
        if (slot === 0) {
            _srcA = "";
            _srcA = src;
        } else {
            _srcB = "";
            _srcB = src;
        }
    }

    function _show(src: string): void {
        const other = 1 - _front;

        if (!crossfade || src === "") {
            _setSlot(other, "");
            _setSlot(_front, src);
            return;
        }

        if ((other === 0 ? _srcA : _srcB) !== "") {
            _setSlot(_front, src);
            return;
        }

        _front = other;
        _setSlot(other, src);
    }

    function _slotUpdated(slot: int, imgStatus: int, imgOpacity: real): void {
        if (slot !== _front)
            return;
        if (imgStatus === Image.Error || (imgStatus === Image.Ready && imgOpacity >= 1))
            _setSlot(1 - slot, "");
    }

    implicitWidth: height

    Component.onCompleted: {
        _srcA = source;
        _armed = true;
    }

    onSourceChanged: {
        if (_armed)
            _show(source);
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.showBackground ? Qt.alpha(Colors.surface_container_high, Tokens.targetOpacity) : "transparent"
        opacity: root._showPlaceholder ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            Fade {}
        }

        TextIcon {
            anchors.centerIn: parent
            text: root.fallbackIcon
            size: root.fallbackIconSize
        }
    }

    Loader {
        id: loader

        anchors.fill: parent
        active: root.active || opacity > 0
        opacity: root.active ? 1 : 0

        sourceComponent: Item {
            id: stack

            readonly property Item frontItem: root._front === 0 ? slotA.item : slotB.item
            readonly property Item backItem: root._front === 0 ? slotB.item : slotA.item

            readonly property int status: frontItem ? frontItem.status : Image.Null //qmllint disable missing-property
            readonly property real progress: frontItem ? frontItem.progress : 0 //qmllint disable missing-property
            readonly property int frames: frontItem ? frontItem.frames : 1 //qmllint disable missing-property
            readonly property bool ready: status === Image.Ready || (backItem ? backItem.status === Image.Ready : false) //qmllint disable missing-property

            anchors.fill: parent
            layer.enabled: root._useLayer
            layer.smooth: true
            layer.effect: root._useLayer ? fx : null

            Loader {
                id: slotA

                anchors.fill: parent
                z: root._front === 0 ? 1 : 0
                active: root._srcA !== ""
                sourceComponent: root.animated ? animComponent : stillComponent
                onLoaded: {
                    item.slot = 0; //qmllint disable missing-property
                    item.src = root._srcA; //qmllint disable missing-property
                }
            }

            Loader {
                id: slotB

                anchors.fill: parent
                z: root._front === 1 ? 1 : 0
                active: root._srcB !== ""
                sourceComponent: root.animated ? animComponent : stillComponent
                onLoaded: {
                    item.slot = 1; //qmllint disable missing-property
                    item.src = root._srcB; //qmllint disable missing-property
                }
            }
        }

        Behavior on opacity {
            enabled: !root.active

            Fade {}
        }
    }

    Component {
        id: stillComponent

        Image {
            property int slot: -1
            property string src: ""
            readonly property int frames: 1

            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: root.cache
            source: root._hasValidSize ? src : ""
            sourceSize: root.sourceSize
            transformOrigin: Item.Center
            scale: root.contentScale
            opacity: status === Image.Ready ? 1 : 0

            onStatusChanged: root._slotUpdated(slot, status, opacity)
            onOpacityChanged: root._slotUpdated(slot, status, opacity)

            Behavior on opacity {
                Fade {}
            }
            Behavior on scale {
                Pop {}
            }
        }
    }

    Component {
        id: animComponent

        AnimatedImage {
            property int slot: -1
            property string src: ""
            readonly property int frames: frameCount

            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: root.cache
            source: root._hasValidSize ? src : ""
            sourceSize: root.sourceSize
            transformOrigin: Item.Center
            scale: root.contentScale
            opacity: status === Image.Ready ? 1 : 0

            paused: root.paused
            playing: root.playing
            currentFrame: root.currentFrame

            onStatusChanged: root._slotUpdated(slot, status, opacity)
            onOpacityChanged: root._slotUpdated(slot, status, opacity)

            Behavior on opacity {
                Fade {}
            }
            Behavior on scale {
                Pop {}
            }
        }
    }

    Component {
        id: fx

        MultiEffect {
            autoPaddingEnabled: false

            blurEnabled: root._useBlur
            blur: root.blur
            blurMax: root.blurMax

            colorization: root._useTint ? root.tint.a : 0
            colorizationColor: root.tint

            maskEnabled: root._useMask
            maskSource: maskItem
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0

            Item {
                id: maskItem

                width: root.width
                height: root.height
                layer.enabled: root._useMask
                visible: false

                Rectangle {
                    anchors.fill: parent
                    radius: root.radius
                }
            }
        }
    }
}
