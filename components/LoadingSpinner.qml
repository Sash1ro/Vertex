import QtQuick
import QtQuick.Shapes
import qs.animations
import qs.services

Item {
    id: root

    property real size: Utils.s(20)
    property real lineWidth: 3
    property color color: Colors.primary
    property color trackColor: Colors.transparent
    property bool showTrack: true
    property bool running: true
    property int cycleDuration: 1300   // grow + shrink time (ms)
    property int spinDuration: 1800    // one full rotation (ms)
    property int capStyle: ShapePath.RoundCap

    readonly property real _radius: (Math.min(width, height) - lineWidth) / 2
    readonly property real _minSweep: 18
    readonly property real _maxSweep: 270

    property real _head: _minSweep   // leading edge (deg)
    property real _tail: 0           // trailing edge (deg)
    property real _offset: 0         // accumulated offset to keep motion continuous

    implicitWidth: size
    implicitHeight: size

    opacity: running ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        Fade {}
    }

    Shape {
        anchors.fill: parent
        visible: root.showTrack
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.trackColor
            strokeWidth: root.lineWidth
            fillColor: "transparent"

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root._radius
                radiusY: root._radius
                startAngle: 0
                sweepAngle: 360
            }
        }
    }

    Shape {
        id: arcShape

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.lineWidth
            fillColor: "transparent"
            capStyle: root.capStyle

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root._radius
                radiusY: root._radius
                startAngle: -90 + root._offset + root._tail
                sweepAngle: root._head - root._tail
            }
        }

        RotationAnimator on rotation {
            from: 0
            to: 360
            duration: root.spinDuration
            loops: Animation.Infinite
            running: root.visible
        }
    }

    SequentialAnimation {
        running: root.visible
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "_head"
            from: root._minSweep
            to: root._maxSweep
            duration: root.cycleDuration / 2
            easing.type: Easing.InOutCubic
        }
        NumberAnimation {
            target: root
            property: "_tail"
            from: 0
            to: root._maxSweep - root._minSweep
            duration: root.cycleDuration / 2
            easing.type: Easing.InOutCubic
        }

        ScriptAction {
            script: {
                root._offset = (root._offset + root._maxSweep - root._minSweep) % 360;
                root._tail = 0;
                root._head = root._minSweep;
            }
        }
    }
}
