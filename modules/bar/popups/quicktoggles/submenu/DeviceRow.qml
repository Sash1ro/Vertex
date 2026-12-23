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
    property bool failed: false

    signal clicked

    width: ListView.view ? ListView.view.width : implicitWidth
    implicitHeight: row.implicitHeight + Utils.s(10)
    radius: Utils.s(Tokens.radius.small) //qmllint disable missing-property
    color: Colors.transparent

    Ripple {
        id: ripple

        radius: root.radius
        hovered: area.containsMouse
    }

    Behavior on color {
        Tint {}
    }

    SMArea {
        id: area

        anchors.fill: parent
        onLeftClicked: root.clicked()

        onPressed: mouse => ripple.trigger(mouse.x, mouse.y)
        onReleased: ripple.release()
        onCanceled: ripple.release()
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

            LoadingSpinner {
                anchors.centerIn: parent
                opacity: root.busy ? 1 : 0
                visible: opacity > 0
                running: root.busy
            }
 
            TextIcon {
                id: checkIcon

                readonly property bool active: (root.connected || root.failed) && !root.busy

                anchors.centerIn: parent
                text: !root.connected ? "exclamation" : "check"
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

                Jiggle {
                    id: jiggle

                    target: checkIcon
                }
            }
        }
    }
}
