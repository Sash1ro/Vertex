pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.animations
import qs.components
import qs.config
import qs.services

Item {
    id: root

    property string title: ""
    property bool shown: false

    property var service: null

    property bool powered: false
    property bool scanning: false

    property string offIcon: "power_off"
    property string offText: "Disabled"
    property string emptyIcon: "search_off"
    property string emptyText: "Nothing found"

    property alias model: list.model
    property alias delegate: list.delegate
    readonly property alias count: list.count

    property real pad: Utils.s(10)
    property real maxListHeight: Utils.s(240)

    property bool scanHeld: false

    readonly property bool showState: !powered || list.count === 0

    signal powerToggled(bool checked)

    function holdScan(want: bool): void {
        if (!service || want === scanHeld)
            return;
        scanHeld = want;
        if (want)
            service.acquireScan();
        else
            service.releaseScan();
    }

    onShownChanged: holdScan(shown)
    Component.onCompleted: holdScan(shown)
    Component.onDestruction: holdScan(false)

    implicitHeight: layout.implicitHeight + 2 * pad

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Colors.surface_container_high, Tokens.targetOpacity)
        radius: Utils.s(Tokens.radius.normal) //qmllint disable missing-property
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: root.pad
        spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

        RowLayout {
            Layout.fillWidth: true
            spacing: Utils.s(Tokens.spacing.normal) //qmllint disable missing-property

            SText {
                Layout.alignment: Qt.AlignVCenter
                text: root.title
            }

            Item {
                Layout.fillWidth: true
            }

            TextIcon {
                id: scanIcon

                Layout.alignment: Qt.AlignVCenter
                visible: root.powered && root.scanning && list.count > 0
                text: "progress_activity"
                color: Colors.on_surface_variant
                renderType: Text.CurveRendering

                Loading {
                    target: scanIcon
                    running: scanIcon.visible
                    circular: true
                }
            }

            SSwitch {
                Layout.alignment: Qt.AlignVCenter
                onToggled: root.powerToggled(checked)

                Binding on checked {
                    value: root.powered
                }
            }
        }

        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property
            visible: root.showState

            TextIcon {
                id: stateIcon

                anchors.verticalCenter: parent.verticalCenter
                text: !root.powered ? root.offIcon : root.scanning ? "hourglass_top" : root.emptyIcon
                color: Colors.on_surface_variant
                renderType: Text.CurveRendering

                Loading {
                    target: stateIcon
                    running: root.powered && root.scanning
                }
            }

            SText {
                anchors.verticalCenter: parent.verticalCenter
                text: !root.powered ? root.offText : root.scanning ? "Searching…" : root.emptyText
                alt: true
            }
        }

        ListView {
            id: list

            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, root.maxListHeight)
            visible: root.powered && count > 0
            clip: true
            interactive: contentHeight > height
            spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property
        }
    }
}
