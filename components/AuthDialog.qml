pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

Item {
    id: root

    property bool active: false
    property string iconName: ""
    property string fallbackIcon: "security"
    property string title: qsTr("Authentication required")
    property string message: ""
    property string prompt: ""
    property bool showField: false
    property bool canRespond: false
    property bool secure: true
    property string messageText: ""
    property bool isError: false
    property string confirmText: qsTr("Authenticate")

    readonly property bool hasIcon: iconName !== ""
    readonly property real padding: Utils.s(24)
    property bool present: false
    property bool shown: false

    signal submitted(string response)
    signal cancelled
    signal closed

    function reset(): void {
        field.text = "";
    }

    function shake(): void {
        field.shake();
    }

    function updateFocus(): void {
        if (canRespond)
            field.textInput.forceActiveFocus();
        else
            root.forceActiveFocus();
    }

    function submit(): void {
        if (!canRespond || field.text === "")
            return;
        const response = field.text;
        field.text = "";
        root.submitted(response);
    }

    onActiveChanged: {
        if (shown)
            present = active;
    }
    onCanRespondChanged: Qt.callLater(updateFocus)

    Keys.onEscapePressed: root.cancelled()

    Component.onCompleted: {
        if (!root.active) {
            root.closed();
            return;
        }
        root.shown = true;
        root.present = true;
        Qt.callLater(updateFocus);
    }

    implicitHeight: bg.implicitHeight
    implicitWidth: bg.implicitWidth

    Background {
        id: bg

        showCondition: root.present
        anchors.fill: parent
        implicitWidth: Utils.s(360)
        implicitHeight: mainLayout.implicitHeight + 2 * root.padding

        onOpacityChanged: {
            if (opacity <= 0 && root.shown)
                root.closed();
        }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: mainLayout

            anchors.fill: parent
            anchors.margins: root.padding
            spacing: Utils.s(20)

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: Utils.s(64)
                implicitHeight: Utils.s(64)
                radius: height / 2
                color: Qt.alpha(Colors.primary, 0.12)

                IconImage {
                    anchors.centerIn: parent
                    visible: root.hasIcon
                    source: root.hasIcon ? Quickshell.iconPath(root.iconName, Apps.fallbackIcon) : ""
                    implicitSize: Utils.s(36)
                }

                TextIcon {
                    anchors.centerIn: parent
                    visible: !root.hasIcon
                    text: root.fallbackIcon
                    size: Utils.s(32)
                    color: Colors.primary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Utils.s(6)

                SText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: root.title
                    bolder: true
                    color: Colors.on_surface
                }

                SText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    visible: root.message !== ""
                    text: root.message
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    alt: true
                    color: Colors.on_surface_variant
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Utils.s(8)
                visible: root.showField || root.messageText !== ""

                STextField {
                    id: field

                    Layout.fillWidth: true
                    visible: root.showField
                    enabled: root.canRespond
                    busy: !root.canRespond
                    placeholder: root.prompt || qsTr("Password")
                    secure: root.secure
                    onAccepted: root.submit()
                }

                SText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    visible: root.messageText !== ""
                    text: root.messageText
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    alt: true
                    size: Tokens.fontSize.medium //qmllint disable missing-property
                    color: root.isError ? Colors.error : Colors.on_surface_variant

                    onVisibleChanged: if (visible && root.isError)
                        field.shake()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Utils.s(8)
                uniformCellSizes: true

                TextButton {
                    Layout.fillWidth: true
                    text: qsTr("Cancel")
                    onLeftClicked: root.cancelled()
                }

                TextButton {
                    Layout.fillWidth: true
                    text: root.confirmText
                    primary: true
                    enabled: root.canRespond && field.text !== ""
                    onLeftClicked: root.submit()
                }
            }
        }
    }
}
