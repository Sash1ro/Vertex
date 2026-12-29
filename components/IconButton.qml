pragma ComponentBehavior: Bound

import QtQuick
import qs.animations
import qs.config
import qs.services

Rectangle {
    id: root

    property real iconSize: Tokens.iconSize.big //qmllint disable missing-property
    property real pad: Utils.s(2)
    property bool fill: false
    property string icon: "ads_click"
    property real pressedRatio: 0.9

    property bool animateIcon: false

    property color rippleColor: Colors.on_surface_variant
    property color iconColor: Colors.on_surface
    property real hoverAlpha: 0.1

    readonly property real iconPx: Math.round(Utils.s(iconSize))
    readonly property real padPx: Math.round(pad)

    signal leftClicked(MouseEvent mouse)
    signal rightClicked(MouseEvent mouse)
    signal middleClicked(MouseEvent mouse)
    signal wheelUp(WheelEvent wheel)
    signal wheelDown(WheelEvent wheel)

    color: Colors.transparent
    radius: height / 2

    implicitWidth: iconPx + padPx * 2
    implicitHeight: iconPx + padPx * 2

    opacity: enabled ? 1 : 0.35

    Behavior on opacity {
        Fade {}
    }

    Ripple {
        id: ripple

        hovered: marea.containsMouse
        rippleColor: root.rippleColor
    }

    TextIcon {
        id: iconItem

        x: root.padPx
        y: root.padPx
        width: root.iconPx
        height: root.iconPx
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter

        fill: root.fill ? 1 : 0
        text: root.icon
        color: root.iconColor
        size: root.iconSize

        scale: marea.pressed ? root.pressedRatio : 1
        renderType: root.animateIcon ? Text.CurveRendering : Text.NativeRendering

        Behavior on scale {
            Settle {
                duration: Motion.outMs
            }
        }
    }

    SMArea {
        id: marea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onPressed: mouse => ripple.trigger(mouse.x, mouse.y)
        onReleased: ripple.release()
        onCanceled: ripple.release()

        onLeftClicked: m => root.leftClicked(m)
        onRightClicked: m => root.rightClicked(m)
        onMiddleClicked: m => root.middleClicked(m)
        onWheelUp: m => root.wheelUp(m)
        onWheelDown: m => root.wheelDown(m)
    }

    Behavior on color {
        Tint {}
    }
}
