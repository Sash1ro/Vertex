import QtQuick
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

    signal accepted

    implicitWidth: Utils.s(200)
    implicitHeight: inputLayout.implicitHeight + 2 * padding

    radius: Utils.s(Tokens.radius.normal) //qmllint disable missing-property
    color: Qt.alpha(Colors.surface_container, Tokens.targetOpacity)
    opacity: enabled ? 1 : 0.5

    // border.width: 1
    // border.color: input.activeFocus ? Colors.primary : Qt.alpha(Colors.outline_variant, 0.7)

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
}
