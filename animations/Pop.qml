import QtQuick

NumberAnimation {
    property real overshoot: 1.6

    duration: Motion.popMs//qmllint disable missing-property
    easing.type: Easing.OutBack
    easing.overshoot: overshoot
}
