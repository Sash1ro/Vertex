pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.animations
import qs.config
import qs.services

Item {
    id: avatar

    property string avatarPath: Cache.user?.avatar ?? "" //qmllint disable missing-property
    property string username: SysInfo.username ?? ""

    implicitWidth: Utils.s(Tokens.iconSize.xxl) //qmllint disable missing-property
    implicitHeight: implicitWidth

    LoadedImage {
        id: face

        anchors.fill: parent
        animated: true
        source: avatar.avatarPath
        sourceSize: Qt.size(width * 2, height * 2)
        visible: false
    }

    Rectangle {
        id: faceMask

        anchors.fill: parent
        radius: width / 2
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        source: face
        maskEnabled: true
        maskSource: faceMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        visible: face.status === Image.Ready
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Colors.surface_container_high
        visible: face.status !== Image.Ready

        SText {
            anchors.centerIn: parent
            text: avatar.username.charAt(0).toUpperCase()
            size: Utils.s(34)
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -Utils.s(3)
        radius: width / 2
        color: "transparent"
        border.width: Utils.s(2)
        border.color: Colors.outline_variant

        Behavior on border.color {
            Tint {}
        }
    }
}
