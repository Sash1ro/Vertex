pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.animations
import qs.components
import qs.config
import qs.services

Rectangle {
    id: root

    property string icon: ""
    property string name: ""
    property string status: ""
    property bool connected: false
    property bool busy: false

    signal clicked

    width: ListView.view ? ListView.view.width : implicitWidth
    implicitHeight: row.implicitHeight + Utils.s(10)
    radius: Utils.s(Tokens.radius.small) //qmllint disable missing-property
    color: Qt.alpha(Colors.on_surface_variant, area.containsMouse ? 0.12 : 0)

    Behavior on color {
        Tint {}
    }

    SMArea {
        id: area

        anchors.fill: parent
        onLeftClicked: root.clicked()
    }

    RowLayout {
        id: row

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Utils.s(10)
        anchors.rightMargin: Utils.s(10)
        spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

        TextIcon {
            Layout.alignment: Qt.AlignVCenter
            text: root.icon
            color: root.connected ? Colors.primary : Colors.on_surface_variant

            Behavior on color {
                Tint {}
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            SText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.name
            }

            SText {
                Layout.fillWidth: true
                visible: root.status !== ""
                elide: Text.ElideRight
                text: root.status
                alt: true
                color: Colors.on_surface_variant
            }
        }

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: checkIcon.implicitWidth
            implicitHeight: checkIcon.implicitHeight

            TextIcon {
                id: spinner

                anchors.centerIn: parent
                text: "progress_activity"
                color: Colors.primary
                opacity: root.busy ? 1 : 0
                visible: opacity > 0
                scale: opacity > 0 ? 1 : 0.4
                renderType: Text.CurveRendering

                Behavior on opacity {
                    Fade {}
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 350
                        easing.type: Easing.OutBack
                    }
                }

                Loading {
                    target: spinner
                    running: root.busy
                    circular: true
                }
            }

            TextIcon {
                id: checkIcon

                readonly property bool active: root.connected && !root.busy

                anchors.centerIn: parent
                text: "check"
                color: Colors.primary
                opacity: active ? 1 : 0
                scale: active ? 1 : 0.4
                visible: opacity > 0
                renderType: Text.CurveRendering

                onActiveChanged: {
                    jiggle.stop();
                    rotation = 0;
                    if (active)
                        jiggle.start();
                }

                Behavior on opacity {
                    Fade {}
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 350
                        easing.type: Easing.OutBack
                        easing.overshoot: 2.5
                    }
                }

                SequentialAnimation {
                    id: jiggle

                    PauseAnimation {
                        duration: 120
                    }
                    RotationAnimator {
                        target: checkIcon
                        from: 0
                        to: 20
                        duration: 110
                        easing.type: Easing.OutQuad
                    }
                    RotationAnimator {
                        target: checkIcon
                        from: 20
                        to: -14
                        duration: 150
                        easing.type: Easing.InOutSine
                    }
                    RotationAnimator {
                        target: checkIcon
                        from: -14
                        to: 7
                        duration: 140
                        easing.type: Easing.InOutSine
                    }
                    RotationAnimator {
                        target: checkIcon
                        from: 7
                        to: 0
                        duration: 160
                        easing.type: Easing.OutQuad
                    }
                }
            }
        }
    }
}
