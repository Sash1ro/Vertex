import QtQuick
import qs.services

SequentialAnimation {
    id: shakeAnim

    required property var target

    NumberAnimation {
        target: shakeAnim.target
        property: "x"
        to: -Utils.s(10)
        duration: 50
        easing.type: Easing.OutQuad
    }
    NumberAnimation {
        target: shakeAnim.target
        property: "x"
        to: Utils.s(8)
        duration: 80
        easing.type: Easing.InOutQuad
    }
    NumberAnimation {
        target: shakeAnim.target
        property: "x"
        to: -Utils.s(5)
        duration: 70
        easing.type: Easing.InOutQuad
    }
    NumberAnimation {
        target: shakeAnim.target
        property: "x"
        to: 0
        duration: 60
        easing.type: Easing.OutQuad
    }
}
