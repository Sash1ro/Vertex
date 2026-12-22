pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.config
import qs.enums
import qs.services

BarWidget {
    id: root

    property color text_color: Colors.on_surface

    implicitWidth: Math.ceil(row.implicitWidth + 2 * padding)
    hovered: area.containsMouse

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Tokens.spacing.small //qmllint disable missing-property

        // SText {
        //     id: date

        //     text: Time.date
        //     anchors.baseline: time.baseline
        //     alt: true
        // }

        SText {
            id: time

            anchors.verticalCenter: parent.verticalCenter
            // anchors.verticalCenterOffset: 1
            text: Time.time
            color: Colors.on_surface
        }
    }

    SMArea {
        id: area

        onLeftClicked: PopupService.toggle(PopupId.Calendar, root, root.targetScreen)
        onPressed: mouse => root.pressed(mouse.x, mouse.y)
        onReleased: root.released()
        onCanceled: root.released()
    }
}
