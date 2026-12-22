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
    property string _frontSource: ""
    property string _backSource: ""
    property bool _armed: false

    function _onFrontUpdated(imgStatus: int, imgOpacity: real): void {
        if (imgStatus === Image.Error || (imgStatus === Image.Null && _frontSource === "") || (imgStatus === Image.Ready && imgOpacity >= 1))
            _backSource = "";
    }

    implicitWidth: height

    Component.onCompleted: {
        _frontSource = source;
        _armed = true;
    }

    onSourceChanged: {
        if (!_armed) {
            _frontSource = source;
            return;
        }
        _backSource = (crossfade && source !== "") ? _frontSource : "";
        _frontSource = source;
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

            readonly property int status: frontLoader.item ? frontLoader.item.status : Image.Null //qmllint disable missing-property
            readonly property real progress: frontLoader.item ? frontLoader.item.progress : 0 //qmllint disable missing-property
            readonly property int frames: frontLoader.item ? frontLoader.item.frames : 1 //qmllint disable missing-property
            readonly property bool ready: status === Image.Ready || (backLoader.item ? backLoader.item.status === Image.Ready : false) //qmllint disable missing-property

            anchors.fill: parent
            layer.enabled: root._useLayer
            layer.smooth: true
            layer.effect: root._useLayer ? fx : null

            Loader {
                id: backLoader

                anchors.fill: parent
                active: root.crossfade && root._backSource !== "" && root._hasValidSize
                sourceComponent: backComponent
            }

            Loader {
                id: frontLoader

                anchors.fill: parent
                sourceComponent: root.animated ? animComponent : stillComponent
            }
        }

        Behavior on opacity {
            enabled: !root.active

            Fade {}
        }
    }

    Component {
        id: backComponent

        Image {
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: root.cache
            source: root._hasValidSize ? root._backSource : ""
            sourceSize: root.sourceSize
            scale: root.contentScale
            transformOrigin: Item.Center
        }
    }

    Component {
        id: stillComponent

        Image {
            readonly property int frames: 1

            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: root.cache
            source: root._hasValidSize ? root._frontSource : ""
            sourceSize: root.sourceSize
            transformOrigin: Item.Center
            scale: root.contentScale
            opacity: status === Image.Ready ? 1 : 0

            onStatusChanged: root._onFrontUpdated(status, opacity)
            onOpacityChanged: root._onFrontUpdated(status, opacity)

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
            readonly property int frames: frameCount

            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: root.cache
            source: root._hasValidSize ? root._frontSource : ""
            sourceSize: root.sourceSize
            transformOrigin: Item.Center
            scale: root.contentScale
            opacity: status === Image.Ready ? 1 : 0

            paused: root.paused
            playing: root.playing
            currentFrame: root.currentFrame

            onStatusChanged: root._onFrontUpdated(status, opacity)
            onOpacityChanged: root._onFrontUpdated(status, opacity)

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
