pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services

Item {
    id: root

    property double size: Utils.s(10)

    anchors.verticalCenter: parent.verticalCenter

    implicitWidth: sep.implicitWidth
    implicitHeight: sep.implicitHeight

    Rectangle {
        id: sep

        anchors.centerIn: parent
        implicitHeight: root.size
        implicitWidth: 2
        color: Colors.primary
    }
}
