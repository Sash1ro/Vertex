pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.animations
import qs.config
import qs.services

Switch {
    id: control

    property real trackWidth: Utils.s(44)
    property real trackHeight: Utils.s(24)
    property real inset: Utils.s(3)
    property real stretch: Utils.s(6)

    padding: 0
    opacity: enabled ? 1 : 0.4
    background: null

    indicator: Rectangle {
        id: track

        implicitWidth: control.trackWidth
        implicitHeight: control.trackHeight
        x: control.leftPadding
        y: control.topPadding + (control.availableHeight - height) / 2
        radius: height / 2
        color: control.checked ? Colors.primary : Colors.surface_container_highest

        Behavior on color {
            Tint {}
        }

        Rectangle {
            id: knob

            property real pos: control.visualPosition
            readonly property bool moving: Math.abs(pos - control.visualPosition) > 0.01
            readonly property real size: track.height - control.inset * 2

            width: size + (control.down || moving ? control.stretch : 0)
            height: size
            radius: height / 2
            x: control.inset + pos * (track.width - width - control.inset * 2)
            y: control.inset
            color: control.checked ? Colors.surface : Colors.on_surface_variant

            Behavior on pos {
                enabled: !control.pressed

                Reposition {}
            }

            Behavior on width {
                Resize {}
            }

            Behavior on color {
                Tint {}
            }
        }
    }
}
