import QtQuick

SequentialAnimation {
    id: flipAnim

    required property var target
    property bool circular: false
    property int turnDuration: 1000

    readonly property int halfDuration: circular ? turnDuration / 2 : 650
    readonly property int pauseDuration: circular ? 0 : 350
    readonly property int easingType: circular ? Easing.Linear : Easing.InOutCubic

    loops: Animation.Infinite
    running: false

    onRunningChanged: {
        if (!running && target)
            target.rotation = 0;
    }

    RotationAnimator {
        target: flipAnim.target
        from: 0
        to: 180
        duration: flipAnim.halfDuration
        easing.type: flipAnim.easingType
    }

    PauseAnimation {
        duration: flipAnim.pauseDuration
    }

    RotationAnimator {
        target: flipAnim.target
        from: 180
        to: 360
        duration: flipAnim.halfDuration
        easing.type: flipAnim.easingType
    }

    PauseAnimation {
        duration: flipAnim.pauseDuration
    }
}
