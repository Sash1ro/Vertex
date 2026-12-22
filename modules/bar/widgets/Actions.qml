pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.animations
import qs.components
import qs.config
import qs.enums
import qs.services

BarWidget {
    id: root

    readonly property int iconSize: 20

    implicitWidth: Math.ceil(row.implicitWidth + padding)

    hovered: area.containsMouse

    SMArea {
        id: area

        anchors.fill: parent

        onPressed: mouse => root.pressed(mouse.x, mouse.y)
        onReleased: root.released()
        onCanceled: root.released()

        onLeftClicked: PopupService.toggle(PopupId.QuickToggles, root, root.targetScreen)
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Utils.s(Tokens.spacing.verySmall) //qmllint disable missing-property

        TextIcon {
            id: icon

            text: Network.getInternetIcon()
            size: root.iconSize
        }

        TextIcon {
            id: iconB

            visible: !Bluetooth.adapterBlocked
            text: Bluetooth.getBluetoothIcon()
            size: root.iconSize //qmllint disable missing-property
        }

        TextIcon {
            id: iconV

            anchors.verticalCenter: parent.verticalCenter
            size: root.iconSize //qmllint disable missing-property
            text: Audio.getVolumeIcon()
        }
    }
}
