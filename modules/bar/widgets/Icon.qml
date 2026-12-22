pragma ComponentBehavior: Bound

import QtQuick
import Qt5Compat.GraphicalEffects
import qs.components
import qs.services

BarWidget {
    id: root

    property double iconSize: Utils.s(24)

    implicitWidth: iconSize

    Image {
        id: icon

        anchors.fill: parent
        sourceSize: Qt.size(root.iconSize, root.iconSize)

        asynchronous: true
        source: Session.osIconPath
        fillMode: Image.PreserveAspectFit
        smooth: true

        layer.enabled: true
        layer.effect: ColorOverlay {
            color: Colors.primary
        }
    }
}
