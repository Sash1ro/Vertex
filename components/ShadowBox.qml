pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services

Item {
    id: shadowBox

    readonly property real ext: 72
    readonly property bool useCutout: Colors.getBg().a < 0.999
    property real radius: Utils.s(Tokens.radius.medium)  //qmllint disable missing-property 

    opacity: 1
    scale: 1
    transformOrigin: Item.Top

    ShaderEffect {
        property vector2d size: Qt.vector2d(width, height)
        property vector2d cardSize: Qt.vector2d(shadowBox.width, shadowBox.height)
        property vector2d offset1: Qt.vector2d(0, 0)
        property vector2d offset2: Qt.vector2d(0, 6)
        property real radius: shadowBox.radius
        property real blur1: 48
        property real blur2: 24
        property real cutout: shadowBox.useCutout ? 1.0 : 0.0
        property color color1: Qt.alpha(Colors.shadow, 0.12)
        property color color2: Qt.alpha(Colors.shadow, 0.20)

        anchors.fill: parent
        anchors.margins: -shadowBox.ext

        fragmentShader: Quickshell.shellPath("assets/shaders/shadow.frag.qsb")
    }
}
