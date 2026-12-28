pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.animations
import qs.config
import qs.services

Rectangle {
    id: root

    property int size: Tokens.fontSize.medium //qmllint disable missing-property
    property string placeholder: ""
    property alias text: input.text
    property alias textInput: input
    property real padding: Utils.s(8)

    property bool secure: false
    property bool hidden: true

    property bool busy: false

    signal accepted

    function shake() {
        shakeAnim.restart();
    }

    function focusText() {
        input.forceActiveFocus();
    }

    implicitWidth: Utils.s(200)
    implicitHeight: inputLayout.implicitHeight + 2 * padding

    radius: Utils.s(Tokens.radius.normal) //qmllint disable missing-property
    color: Qt.alpha(Colors.surface_container, Tokens.targetOpacity)
    opacity: enabled ? 1 : 0.5

    // border.width: 1
    // border.color: input.activeFocus ? Colors.primary : Qt.alpha(Colors.outline_variant, 0.7)

    transform: Translate {
        id: shakeOffset
    }

    Behavior on border.color {
        Tint {}
    }

    TapHandler {
        onTapped: input.forceActiveFocus()
    }

    RowLayout {
        id: inputLayout

        anchors.fill: parent
        anchors.margins: root.padding

        STextInput {
            id: input

            password: root.secure && root.hidden
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignLeft
            verticalAlignment: Qt.AlignVCenter
            focus: true

            clip: true
            size: root.size
            placeholder: root.placeholder
            onAccepted: root.accepted()
        }

        IconButton {
            visible: root.secure
            icon: root.hidden ? "visibility" : "visibility_off"
            onLeftClicked: root.hidden = !root.hidden
        }
    }

    Item {
        id: busyTrack

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Utils.s(2)

        opacity: root.busy ? 1 : 0
        visible: opacity > 0

        layer.enabled: busyTrack.visible
        layer.smooth: true
        layer.samples: 4
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: trackMask
        }

        Behavior on opacity {
            Fade {}
        }

        Item {
            id: trackMask

            width: busyTrack.width
            height: busyTrack.height
            layer.enabled: true
            layer.smooth: true
            layer.samples: 4
            visible: false

            Rectangle {
                width: root.width
                height: root.height
                anchors.bottom: parent.bottom
                radius: root.radius
                antialiasing: true
            }
        }

        Rectangle {
            id: busyBar

            width: busyTrack.width * 0.3
            height: parent.height
            radius: height / 2
            color: Colors.primary

            NumberAnimation on x {
                running: busyTrack.visible
                loops: Animation.Infinite
                from: -busyBar.width
                to: busyTrack.width
                duration: 1000
                easing.type: Easing.InOutQuad
            }
        }
    }

    Shake {
        id: shakeAnim

        target: shakeOffset
    }
}
