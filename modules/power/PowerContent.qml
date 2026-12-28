pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.animations
import qs.components
import qs.config
import qs.services

Item {
    id: root

    readonly property bool active: GlobalState.power
    readonly property real padding: Utils.s(64)
    readonly property real cellSize: Utils.s(88)
    readonly property real cellSpacing: Utils.s(20)

    property bool present: false
    property bool shown: false
    property int selected: 0
    property bool confirming: false
    property var pendingCommand: null

    readonly property var options: [
        {
            label: qsTr("Lock"),
            icon: "lock",
            key: Qt.Key_L,
            danger: false,
            command: ["qs", "ipc", "call", "session", "lock"]
        },
        {
            label: qsTr("Sleep"),
            icon: "nightlight",
            key: Qt.Key_S,
            danger: false,
            command: ["systemctl", "suspend"]
        },
        {
            label: qsTr("Log out"),
            icon: "logout",
            key: Qt.Key_E,
            danger: true,
            command: ["hyprctl", "dispatch", "exit"]
        },
        {
            label: qsTr("Reboot"),
            icon: "replay",
            key: Qt.Key_R,
            danger: true,
            command: ["systemctl", "reboot"]
        },
        {
            label: qsTr("Shut down"),
            icon: "power_settings_new",
            key: Qt.Key_P,
            danger: true,
            command: ["systemctl", "poweroff"]
        }
    ]

    signal closed

    function move(step: int): void {
        selected = (selected + step + options.length) % options.length;
    }

    function runPending(): void {
        if (!pendingCommand)
            return;
        const cmd = pendingCommand;
        pendingCommand = null;
        Quickshell.execDetached(["sh", "-c", "sleep 0.15; exec \"$@\"", "sh"].concat(cmd));
    }

    function activate(index: int): void {
        if (!active || !present || pendingCommand)
            return;
        selected = index;
        const option = options[index];
        if (option.danger && !confirming) {
            confirming = true;
            return;
        }
        pendingCommand = option.command;
        GlobalState.power = false;
    }

    anchors.fill: parent

    onSelectedChanged: confirming = false
    onActiveChanged: {
        if (shown)
            present = active;
    }

    Keys.onPressed: event => {
        event.accepted = true;

        if (event.key === Qt.Key_Left) {
            move(-1);
            return;
        }
        if (event.key === Qt.Key_Right) {
            move(1);
            return;
        }
        if (event.isAutoRepeat)
            return;

        if (event.key === Qt.Key_Escape) {
            GlobalState.power = false;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            activate(selected);
        } else {
            const index = options.findIndex(o => o.key === event.key);
            if (index >= 0)
                activate(index);
            else
                event.accepted = false;
        }
    }

    Component.onCompleted: {
        forceActiveFocus();
        openDelay.start();
    }

    Timer {
        id: openDelay

        interval: 50
        onTriggered: {
            if (!root.active) {
                root.closed();
                return;
            }
            root.shown = true;
            root.present = true;
        }
    }

    Rectangle {
        id: bg

        anchors.fill: parent
        color: Qt.alpha(Colors.bg, 0.7)
        opacity: root.present ? 1 : 0

        onOpacityChanged: {
            if (opacity <= 0 && root.shown) {
                root.runPending();
                root.closed();
            }
        }

        Behavior on opacity {
            Fade {}
        }

        SMArea {
            anchors.fill: parent
            onLeftClicked: GlobalState.power = false
        }

        Column {
            anchors.top: parent.top
            anchors.topMargin: root.padding
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Utils.s(4)

            SText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Time.time
                size: Tokens.fontSize.xxl
            }

            SText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Time.date
                size: Tokens.fontSize.xl
                alt: true
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: Utils.s(24)

            transform: Translate {
                y: root.present ? 0 : Utils.s(16)

                Behavior on y {
                    Settle {}
                }
            }

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                implicitWidth: row.implicitWidth
                implicitHeight: root.cellSize

                Rectangle {
                    x: root.selected * (root.cellSize + root.cellSpacing)
                    width: root.cellSize
                    height: root.cellSize
                    radius: height / 2
                    color: root.confirming ? Colors.error : Colors.primary

                    Behavior on x {
                        Glide {}
                    }

                    Behavior on color {
                        Tint {}
                    }
                }

                Row {
                    id: row

                    spacing: root.cellSpacing

                    Repeater {
                        model: root.options

                        delegate: Item {
                            id: option

                            required property var modelData
                            required property int index

                            readonly property bool current: root.selected === index

                            implicitWidth: root.cellSize
                            implicitHeight: root.cellSize
                            scale: area.pressed ? 0.94 : 1

                            Behavior on scale {
                                Settle {}
                            }

                            TextIcon {
                                anchors.centerIn: parent
                                text: option.modelData.icon
                                size: Tokens.iconSize.xxl
                                color: !option.current ? Colors.on_surface_variant : root.confirming ? Colors.on_error : Colors.on_primary

                                Behavior on color {
                                    Tint {}
                                }
                            }

                            SMArea {
                                id: area

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor

                                onContainsMouseChanged: {
                                    if (containsMouse)
                                        root.selected = option.index;
                                }
                                onLeftClicked: root.activate(option.index)
                            }
                        }
                    }
                }
            }

            SText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.confirming ? qsTr("%1: press again to confirm").arg(root.options[root.selected].label) : root.options[root.selected].label
                size: Tokens.fontSize.xl
                color: root.confirming ? Colors.error : Colors.on_surface
            }
        }

        SText {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.padding
            anchors.horizontalCenter: parent.horizontalCenter
            text: `up ${SysInfo.uptime}`
            size: Tokens.fontSize.medium
            alt: true
        }
    }
}
