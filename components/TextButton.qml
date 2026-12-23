pragma ComponentBehavior: Bound

import QtQuick
import qs.animations
import qs.config
import qs.services

Rectangle {
    id: root

    property string text: ""
    property string icon: ""
    property bool primary: false
    property bool flat: false

    property real fontSize: Tokens.fontSize.normal //qmllint disable missing-property
    property real pressedRatio: 0.96
    property real horizontalPadding: Utils.s(14)
    property real verticalPadding: Utils.s(7)

    property color textColor: primary ? Colors.on_primary : flat ? Colors.primary : Colors.on_surface
    property color rippleColor: textColor

    signal leftClicked
    signal rightClicked
    signal middleClicked

    implicitWidth: content.implicitWidth + 2 * horizontalPadding
    implicitHeight: content.implicitHeight + 2 * verticalPadding

    radius: Utils.s(Tokens.radius.normal) //qmllint disable missing-property
    color: primary ? Colors.primary : flat ? "transparent" : Qt.alpha(Colors.surface_container_highest, Tokens.targetOpacity)
    opacity: enabled ? 1 : 0.4
    scale: marea.pressed ? pressedRatio : 1

    Behavior on color {
        Tint {}
    }

    Behavior on opacity {
        Fade {}
    }

    Behavior on scale {
        Settle {
            duration: Motion.outMs
        }
    }

    Ripple {
        id: ripple

        hovered: marea.containsMouse
        rippleColor: root.rippleColor
    }

    Row {
        id: content

        anchors.centerIn: parent
        spacing: Utils.s(6)

        TextIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            text: root.icon
            color: root.textColor
        }

        SText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            text: root.text
            size: root.fontSize
            color: root.textColor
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

        onLeftClicked: root.leftClicked()
        onRightClicked: root.rightClicked()
        onMiddleClicked: root.middleClicked()
    }
}
