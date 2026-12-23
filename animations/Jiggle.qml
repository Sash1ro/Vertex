import QtQuick

SequentialAnimation {
    id: root

    required property var target

    PauseAnimation {
        duration: 120
    }
    RotationAnimator {
        target: root.target
        from: 0
        to: 20
        duration: 110
        easing.type: Easing.OutQuad
    }
    RotationAnimator {
        target: root.target
        from: 20
        to: -14
        duration: 150
        easing.type: Easing.InOutSine
    }
    RotationAnimator {
        target: root.target
        from: -14
        to: 7
        duration: 140
        easing.type: Easing.InOutSine
    }
    RotationAnimator {
        target: root.target
        from: 7
        to: 0
        duration: 160
        easing.type: Easing.OutQuad
    }
}
