import QtQuick

SequentialAnimation {
    id: root

    required property var target

    loops: Animation.Infinite

    NumberAnimation {
        target: root.target
        property: "opacity"
        to: 0.25
        duration: 1400
        easing.type: Easing.InOutSine
    }
    NumberAnimation {
        target: root.target
        property: "opacity"
        to: 0.9
        duration: 1400
        easing.type: Easing.InOutSine
    }
}
