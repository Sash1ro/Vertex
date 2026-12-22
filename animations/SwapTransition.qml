import QtQuick

SequentialAnimation {
    id: root

    property real level: 1 // 1 = fully present, 0 = gone
    property real offset: 0 // px the content is shifted down while arriving
    property real drift: Motion.drift //qmllint disable missing-property
    property int outMs: Motion.outMs //qmllint disable missing-property
    property int inMs: Motion.inMs //qmllint disable missing-property

    // Fires exactly once per run, while the content is invisible
    signal commit

    NumberAnimation {
        target: root
        property: "level"
        to: 0
        duration: root.outMs
        easing.type: Easing.InCubic
    }

    ScriptAction {
        script: {
            root.offset = root.drift;
            root.commit();
        }
    }

    ParallelAnimation {
        NumberAnimation {
            target: root
            property: "level"
            to: 1
            duration: root.inMs
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: root
            property: "offset"
            to: 0
            duration: root.inMs
            easing.type: Easing.OutCubic
        }
    }
}
