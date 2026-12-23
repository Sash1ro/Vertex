import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.animations
import qs.components
import qs.services

Slider {
    id: root

    property string icon: Audio.getVolumeIcon()
    property string valueText: Math.round(root.value * 100) + "%"
    property bool showValue: true
    property bool disabled: false

    property bool enableSnap: false
    property real snapValue: 0.5
    property real snapThreshold: 0.03

    readonly property real effectiveValue: (root.enableSnap && Math.abs(root.value - root.snapValue) <= root.snapThreshold) ? root.snapValue : root.value

    property color highlightColor: Colors.primary
    property color disabledColor: Qt.darker(Colors.primary)
    property color trackColor: Qt.alpha(Colors.on_surface_variant, 0.25)
    property color handleColor: Colors.surface
    property color handleBorderColor: Colors.primary
    property color contentColor: Colors.on_primary
    property color inactiveContentColor: Colors.on_surface

    property real trackHeight: Utils.s(28)
    property real trackRadius: trackHeight / 2
    property real handleSize: trackHeight - Utils.s(8)
    property real handleBorderWidth: Utils.s(2)
    property real handleGap: Utils.s(4)
    readonly property real maxScale: 1.12

    property bool interacting: false
    property real shownPosition: visualPosition

    readonly property real handleCenterX: (root.handleSize / 2) + root.handleGap + (root.shownPosition * Math.max(0, width - root.handleSize - (root.handleGap * 2)))

    signal middleClicked(m: MouseEvent)

    implicitHeight: root.trackHeight
    Layout.fillWidth: true
    padding: 0
    from: 0
    to: 1

    onPressedChanged: {
        if (pressed) {
            releaseDelay.stop();
            interacting = true;
        } else {
            releaseDelay.restart();
        }
    }

    background: Rectangle {
        id: bg

        readonly property bool iconOnRight: (root.handleCenterX - (root.handleSize / 2) - root.handleGap - Utils.s(6) - iconItem.implicitWidth - Utils.s(12)) < 0
        readonly property bool valueOnLeft: (root.handleCenterX + (root.handleSize / 2) + root.handleGap + Utils.s(6) + valueItem.implicitWidth + Utils.s(12)) > bg.width

        width: parent.width
        height: root.trackHeight
        y: (parent.height - height) / 2
        radius: root.trackRadius
        color: root.trackColor
        clip: true

        Rectangle {
            id: activeTrack

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.min(parent.width, Math.max(0, root.handleCenterX + (root.handleSize / 2) + root.handleGap))
            color: root.disabled ? root.disabledColor : root.highlightColor
            radius: root.trackRadius
            visible: root.value > 0

            Behavior on color {
                Tint {}
            }
        }

        TextIcon {
            id: iconItem

            visible: root.icon !== ""
            text: root.icon
            anchors.verticalCenter: parent.verticalCenter
            x: bg.iconOnRight ? Math.min(valueItem.visible ? valueItem.x - width - Utils.s(8) : parent.width - width - Utils.s(12), root.handleCenterX + (root.handleSize / 2) + Utils.s(8)) : Utils.s(12)

            color: bg.iconOnRight ? root.inactiveContentColor : root.contentColor

            Behavior on color {
                Tint {}
            }
        }

        SText {
            id: valueItem

            visible: root.showValue
            text: root.valueText
            anchors.verticalCenter: parent.verticalCenter
            x: bg.valueOnLeft ? Math.max(iconItem.visible && !bg.iconOnRight ? iconItem.x + iconItem.width + Utils.s(8) : Utils.s(12), root.handleCenterX - (root.handleSize / 2) - width - Utils.s(8)) : parent.width - width - Utils.s(12)
            font.pixelSize: Utils.s(12)
            color: bg.valueOnLeft ? root.contentColor : root.inactiveContentColor

            Behavior on color {
                Tint {}
            }
        }
    }

    handle: Rectangle {
        id: handleItem

        width: root.handleSize
        height: root.handleSize
        x: root.handleCenterX - (width / 2)
        y: (parent.height - height) / 2
        radius: width / 2
        color: root.handleColor
        border.width: root.handleBorderWidth
        border.color: root.disabled ? root.disabledColor : root.handleBorderColor
        scale: root.pressed ? root.maxScale : (root.hovered ? 1.05 : 1.0)

        Behavior on scale {
            Pop {}
        }

        Behavior on border.color {
            Tint {}
        }
    }

    SMArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton

        onMiddleClicked: m => root.middleClicked(m)
        onWheelUp: d => {
            root.value = Math.min(root.to, root.value + 0.05);
            root.moved();
        }
        onWheelDown: d => {
            root.value = Math.max(root.from, root.value - 0.05);
            root.moved();
        }

        cursorShape: root.pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    }

    Timer {
        id: releaseDelay

        interval: 200
        onTriggered: root.interacting = false
    }

    Behavior on shownPosition {
        enabled: !root.pressed

        Glide {}
    }

    Behavior on trackHeight {
        Resize {}
    }
}
