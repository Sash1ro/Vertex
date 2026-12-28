pragma ComponentBehavior: Bound

import QtQuick
import qs.animations
import qs.components
import qs.config
import qs.services

Item {
    id: root

    property bool armed: false
    property string armedId: ""

    readonly property var actions: [
        {
            id: "logout",
            icon: "logout",
            verb: qsTr("log out"),
            run: () => Session.logout()
        },
        {
            id: "shutdown",
            icon: "power_settings_new",
            verb: qsTr("shut down"),
            run: () => Session.shutdown()
        },
        {
            id: "reboot",
            icon: "replay",
            verb: qsTr("restart"),
            run: () => Session.reboot()
        }
    ]

    readonly property var armedAction: actions.find(a => a.id === armedId) ?? null

    readonly property real gap: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

    function arm(id) {
        armedId = id;
        armed = true;
    }

    function cancel() {
        armed = false;
    }

    function confirm() {
        const action = armedAction;
        cancel();
        action?.run();
    }

    function trigger(id) {
        if (armed && armedId === id)
            confirm();
        else
            arm(id);
    }

    implicitWidth: Math.max(buttons.implicitWidth, label.implicitWidth)
    implicitHeight: buttons.implicitHeight + Utils.s(8) + label.implicitHeight

    Row {
        id: buttons

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top

        Repeater {
            model: root.actions

            delegate: Item {
                id: slot

                required property var modelData

                readonly property bool active: root.armed && root.armedId === modelData.id
                readonly property bool hidden: root.armed && !active

                width: hidden ? 0 : btn.implicitWidth + root.gap
                height: btn.implicitHeight
                clip: hidden

                Behavior on width {
                    Reposition {}
                }

                Rectangle {
                    id: ring

                    anchors.centerIn: btn
                    width: btn.width
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: Utils.s(2)
                    border.color: Colors.primary
                    opacity: 0
                    visible: slot.active

                    SequentialAnimation {
                        running: slot.active
                        loops: Animation.Infinite
                        alwaysRunToEnd: true

                        ParallelAnimation {
                            NumberAnimation {
                                target: ring
                                property: "scale"
                                from: 1.0
                                to: 1.45
                                duration: 1100
                                easing.type: Easing.OutCubic
                            }
                            NumberAnimation {
                                target: ring
                                property: "opacity"
                                from: 0.6
                                to: 0.0
                                duration: 1100
                                easing.type: Easing.OutCubic
                            }
                        }
                        PauseAnimation {
                            duration: 150
                        }
                    }
                }

                IconButton {
                    id: btn

                    anchors.centerIn: parent
                    icon: slot.modelData.icon
                    opacity: slot.hidden ? 0 : 1

                    onLeftClicked: root.trigger(slot.modelData.id)

                    Behavior on opacity {
                        Fade {}
                    }
                }
            }
        }

        Item {
            width: root.armed ? cancelBtn.implicitWidth : 0
            height: cancelBtn.implicitHeight
            clip: true

            Behavior on width {
                Reposition {}
            }

            IconButton {
                id: cancelBtn

                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                icon: "close"
                opacity: root.armed ? 0.8 : 0

                onLeftClicked: root.cancel()

                Behavior on opacity {
                    Fade {}
                }
            }
        }
    }

    SText {
        id: label

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: buttons.bottom
        anchors.topMargin: Utils.s(8)

        text: root.armedAction ? qsTr("Click again to %1").arg(root.armedAction.verb) : " "
        alt: true
        opacity: root.armed ? 1 : 0

        transform: Translate {
            y: root.armed ? 0 : Utils.s(6)

            Behavior on y {
                Reposition {}
            }
        }

        Behavior on opacity {
            Fade {}
        }
    }
}
