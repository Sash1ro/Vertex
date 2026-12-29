pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.animations
import qs.components
import qs.config
import qs.enums
import qs.services

ShellPanel {
    id: root

    readonly property int thumbW: Utils.s(256)
    readonly property int thumbH: Math.round(thumbW * 9 / 16)
    readonly property real thumbRadius: Utils.s(Tokens.radius.medium) //qmllint disable missing-property
    readonly property string query: header.text
    readonly property string activeWallpaper: String(Cache.theme.wallpaper.path) //qmllint disable missing-property

    readonly property var filtered: {
        const q = query.trim().toLowerCase();
        if (q === "")
            return Session.wallpapers;
        return Session.wallpapers.filter(p => p.split("/").pop().toLowerCase().includes(q));
    }

    popupId: PopupId.WallSwitcher
    alignment: PanelPosition.Bottom
    padding: Utils.s(Tokens.spacing.big) //qmllint disable missing-property

    clip: true
    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight

    Component.onCompleted: header.focusInput()

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: 0

        SearchHeader {
            id: header

            Layout.fillWidth: true
            icon: "wallpaper"
            placeholder: qsTr("Search wallpaper")
            onAccepted: grid.activateCurrent()
            onKeyPressed: event => event.accepted = grid.handleKey(event)

            Row {
                id: palettes

                visible: Cache.theme.useWallColor //qmllint disable missing-property
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property
                clip: true
                Layout.preferredWidth: implicitWidth

                // Behavior on Layout.preferredWidth {
                //     Pop {}
                // }

                Repeater {
                    model: Ui.sourceColors

                    Item {
                        id: swatch

                        required property int index
                        required property string modelData

                        width: Utils.s(22)
                        height: width

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width
                            height: width
                            radius: Utils.s(Tokens.radius.small) //qmllint disable missing-property
                            color: swatch.modelData
                            border.width: 1
                            border.color: Colors.outline_variant

                            TextIcon {
                                visible: Cache.theme.sourceColorIndex === swatch.index //qmllint disable missing-property
                                anchors.centerIn: parent
                                text: "check_small"
                                scale: visible ? 1 : 0.8

                                Behavior on scale {
                                    Pop {}
                                }
                            }
                        }

                        SMArea {
                            anchors.fill: parent
                            onClicked: Ui.setSourceColorIndex(swatch.index)
                        }
                    }
                }
            }

            IconButton {
                id: refreshB

                readonly property bool busy: Session.wallpapersScanning   // adapt to your property

                icon: "cached"
                animateIcon: true
                onLeftClicked: Session.scanWallpapers(true)

                onBusyChanged: {
                    if (busy) {
                        settleAnim.stop();
                        spinAnim.start();
                    } else {
                        spinAnim.stop();
                        settleAnim.from = rotation;
                        settleAnim.to = (Math.floor(rotation / 360) + 1) * 360;
                        settleAnim.start();
                    }
                }

                NumberAnimation on rotation {
                    id: spinAnim

                    running: false
                    from: 0
                    to: 360
                    duration: 700
                    loops: Animation.Infinite
                }

                NumberAnimation {
                    id: settleAnim

                    target: refreshB
                    property: "rotation"
                    duration: 600
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.4
                }
            }
        }

        SelectionGrid {
            id: grid

            values: root.filtered
            columns: 4
            visibleRows: 3
            itemWidth: root.thumbW
            itemHeight: root.thumbH
            indicatorRadius: root.thumbRadius
            initialIndex: list => {
                if (root.query.trim() !== "")
                    return 0;
                const idx = list.findIndex(p => p === root.activeWallpaper || p.split("/").pop() === root.activeWallpaper.split("/").pop());
                return idx < 0 ? 0 : idx;
            }

            onActivated: index => {
                header.focusInput();
                Ui.setWall(root.filtered[index]);
            }

            delegate: Item {
                id: cell

                required property string modelData
                required property int index

                width: GridView.view.cellWidth
                height: GridView.view.cellHeight

                Rectangle {
                    width: root.thumbW
                    height: root.thumbH
                    radius: root.thumbRadius
                    color: Qt.alpha(Colors.surface_container_highest, Tokens.targetOpacity)

                    TextIcon {
                        id: imgStateIcon

                        anchors.centerIn: parent
                        color: Colors.on_surface_variant
                        text: "hourglass_empty"
                        transformOrigin: Item.Center

                        Loading {
                            target: imgStateIcon
                            running: imgStateIcon.visible && img.status === Image.Loading
                        }
                    }
                }

                LoadedImage {
                    id: img

                    source: cell.modelData
                    radius: root.thumbRadius
                    width: root.thumbW
                    height: root.thumbH

                    Rectangle {
                        readonly property bool active: cell.modelData === root.activeWallpaper || cell.modelData.split("/").pop() === root.activeWallpaper.split("/").pop()

                        anchors.right: parent.right
                        anchors.top: parent.top
                        color: Colors.primary
                        implicitHeight: selectedIcon.implicitHeight + Utils.s(5)
                        implicitWidth: selectedIcon.implicitWidth + Utils.s(5)
                        bottomLeftRadius: root.thumbRadius
                        topRightRadius: root.thumbRadius
                        visible: opacity > 0
                        opacity: active ? 1 : 0
                        scale: active ? 1 : 0.4
                        transformOrigin: Item.TopRight

                        Behavior on opacity {
                            Fade {}
                        }
                        Behavior on scale {
                            Pop {}
                        }

                        TextIcon {
                            id: selectedIcon

                            anchors.centerIn: parent
                            color: Colors.on_primary
                            text: "check"
                        }
                    }
                }

                SMArea {
                    width: root.thumbW
                    height: root.thumbH
                    onLeftClicked: grid.activate(cell.index)
                    onWheelUp: grid.scrollBy(-1)
                    onWheelDown: grid.scrollBy(1)
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

                TextIcon {
                    id: stateIcon

                    anchors.verticalCenter: parent.verticalCenter
                    color: Colors.on_surface_variant
                    text: Session.wallpapersScanned ? "sentiment_dissatisfied" : "hourglass_empty"
                    transformOrigin: Item.Center

                    Loading {
                        target: stateIcon
                        running: Session.wallpapersScanning
                    }
                }

                SText {
                    anchors.verticalCenter: parent.verticalCenter
                    alt: true
                    text: Session.wallpapersScanned ? qsTr("No wallpapers found") : qsTr("Loading…")
                }
            }
        }
    }
}
