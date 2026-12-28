import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Item {
    id: root

    required property ShellScreen targetScreen
    required property PanelWindow bar

    property bool hovered: false
    property real padding: Utils.s(Tokens.spacing.verySmall) //qmllint disable missing-property

    signal pressed(x: real, y: real)
    signal released

    anchors.verticalCenter: parent.verticalCenter
    implicitHeight: Math.round(Tokens.innerBarSpace - Utils.s(Tokens.spacing.medium)) //qmllint disable missing-property

    onPressed: (x, y) => ripple.trigger(x, y)
    onReleased: ripple.release()

    Rectangle {
        anchors.fill: parent
        color: Colors.transparent
        radius: height / 2

        Ripple {
            id: ripple

            hovered: root.hovered
            rippleColor: Colors.on_surface_variant
        }
    }
}
