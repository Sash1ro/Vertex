pragma ComponentBehavior: Bound

import QtQuick
import qs.animations
import qs.config
import qs.services

Rectangle {
    id: root

    // values: [{ value: var, label: string, icon: string }, ...]
    property var current: null
    property var values: []

    signal leftClicked(data: var)

    color: Qt.alpha(Colors.surface_container_highest, Tokens.targetOpacity)
    radius: height / 2

    Item {
        id: perfRow

        readonly property int selIndex: root.values.findIndex(v => v.value === root.current)
        readonly property Item selItem: rep.count > 0 && selIndex >= 0 ? rep.itemAt(selIndex) : null
        readonly property real selW: selItem ? Math.min(selItem.fullW, width * 0.55) : 0 //qmllint disable missing-property
        readonly property real otherW: selItem ? (width - selW) / Math.max(1, root.values.length - 1) : width / Math.max(1, root.values.length)
        readonly property real targetLeft: selIndex * otherW
        readonly property real targetRight: targetLeft + selW

        property bool ready: false
        property bool _retargetQueued: false

        function scheduleRetarget(): void {
            if (_retargetQueued)
                return;
            _retargetQueued = true;
            Qt.callLater(() => {
                _retargetQueued = false;
                retarget();
            });
        }

        function retarget() {
            if (!selItem || width <= 0)
                return;
            if (!ready)
                line.animated = false;
            line.moveTo(targetLeft, targetRight);
            if (!ready) {
                ready = true;
                Qt.callLater(() => line.animated = true);
            }
        }

        onTargetLeftChanged: scheduleRetarget()
        onTargetRightChanged: scheduleRetarget()

        anchors.fill: parent
        anchors.margins: Utils.s(4)

        StretchBar {
            id: line

            height: parent.height
            radius: height / 2
            color: Colors.primary
            visible: perfRow.selItem !== null
        }

        Row {
            anchors.fill: parent

            Repeater {
                id: rep

                model: root.values

                delegate: Item {
                    id: seg

                    required property var modelData
                    required property int index

                    readonly property bool selected: index === perfRow.selIndex
                    readonly property real hpad: Utils.s(12)
                    readonly property real fullW: perfIcon.implicitWidth + Utils.s(6) + perfLabel.implicitWidth + hpad * 2

                    width: selected ? perfRow.selW : perfRow.otherW
                    height: perfRow.height

                    Behavior on width {
                        Settle {}
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: Colors.on_surface
                        opacity: segArea.containsMouse && !seg.selected ? 0.08 : 0

                        Behavior on opacity {
                            Fade {}
                        }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: seg.selected ? Utils.s(6) : 0

                        TextIcon {
                            id: perfIcon

                            anchors.verticalCenter: parent.verticalCenter
                            text: seg.modelData.icon
                            size: Tokens.iconSize.normal //qmllint disable missing-property
                            color: seg.selected ? Colors.on_primary : Colors.on_surface_variant

                            Behavior on color {
                                Tint {}
                            }
                        }

                        SText {
                            id: perfLabel

                            anchors.verticalCenter: parent.verticalCenter
                            text: seg.modelData.label
                            width: seg.selected ? implicitWidth : 0
                            clip: true
                            elide: Text.ElideNone
                            opacity: seg.selected ? 1 : 0
                            color: seg.selected ? Colors.on_primary : Colors.on_surface_variant

                            Behavior on width {
                                Settle {}
                            }

                            Behavior on opacity {
                                Fade {}
                            }
                        }
                    }

                    SMArea {
                        id: segArea

                        anchors.fill: parent
                        onLeftClicked: root.leftClicked(seg.modelData.value)
                    }
                }
            }
        }
    }
}
