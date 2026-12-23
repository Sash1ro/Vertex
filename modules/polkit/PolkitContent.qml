pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services
import Quickshell.Services.Polkit as Pl

Item {
    id: root

    readonly property Pl.AuthFlow flow: Polkit.flow
    readonly property bool active: Polkit.active
    readonly property bool hideInput: !(flow?.responseVisible ?? false)
    readonly property bool canRespond: flow?.isResponseRequired ?? false
    readonly property bool hasIcon: iconName !== ""
    readonly property string prompt: (flow?.inputPrompt ?? "").replace(/:\s*$/, "")
    readonly property string info: flow?.supplementaryMessage ?? ""
    readonly property bool isError: info !== "" ? (flow?.supplementaryIsError ?? false) : (flow?.failed ?? false)
    readonly property string messageText: info !== "" ? info : isError ? qsTr("Authentication failed, try again") : ""
    readonly property real padding: Utils.s(24)

    property string iconName: ""
    property string message: ""
    property bool showField: false
    property bool present: false
    property bool shown: false

    signal closed

    function loadFlow(): void {
        if (!flow)
            return;
        iconName = flow.iconName;
        message = flow.message;
        showField = flow.isResponseRequired;
        field.text = "";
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
        flow.submit(response);
    }

    onFlowChanged: loadFlow()
    onActiveChanged: {
        if (shown)
            present = active;
    }
    onCanRespondChanged: {
        if (canRespond)
            showField = true;
        Qt.callLater(updateFocus);
    }

    Keys.onEscapePressed: Polkit.cancel()

    Component.onCompleted: {
        loadFlow();
        if (!root.active) {
            root.closed();
            return;
        }
        root.shown = true;
        root.present = true;
        Qt.callLater(updateFocus);
    }

    Background {
        showCondition: root.present
        anchors.centerIn: parent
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
                    text: "security"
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
                    text: qsTr("Authentication required")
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
                    placeholder: root.prompt || qsTr("Password")
                    secure: root.hideInput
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
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Utils.s(8)
                uniformCellSizes: true

                TextButton {
                    Layout.fillWidth: true
                    text: qsTr("Cancel")
                    onLeftClicked: Polkit.cancel()
                }

                TextButton {
                    Layout.fillWidth: true
                    text: qsTr("Authenticate")
                    primary: true
                    enabled: root.canRespond && field.text !== ""
                    onLeftClicked: root.submit()
                }
            }
        }
    }
}
