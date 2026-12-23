pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.config
import qs.enums
import qs.services
import qs.modules.panels.quicklaunch

Scope {
    id: root

    property int lingerMs: 2000

    readonly property string activeScreenName: {
        const screens = Quickshell.screens;
        const found = screens.find(s => s.name === PanelService.screenName);
        return found ? found.name : (screens.length > 0 ? screens[0].name : "");
    }

    readonly property var panelComponents: ({
            [PopupId.WallSwitcher]: wallpaperSwitcherComponent,
            [PopupId.QuickLaunch]: quickLaunchComponent
        })

    function componentFor(id: int): Component {
        return panelComponents[id] ?? null;
    }

    Component {
        id: wallpaperSwitcherComponent

        WallpaperSwitcher {}
    }
    Component {
        id: quickLaunchComponent

        QuickLaunch {}
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: host

            required property ShellScreen modelData
            readonly property bool wanted: PanelService.open && modelData.name === root.activeScreenName
            property int lastPopupId: PopupId.None

            onWantedChanged: {
                if (wanted)
                    lastPopupId = PanelService.current;
                else
                    lingerTimer.restart();
            }
            onModelDataChanged: if (wanted)
                lastPopupId = PanelService.current

            Component.onCompleted: if (wanted)
                lastPopupId = PanelService.current

            Connections {
                function onCurrentChanged() {
                    if (host.wanted && PanelService.current !== PopupId.None)
                        host.lastPopupId = PanelService.current;
                }

                target: PanelService
            }

            Timer {
                id: lingerTimer

                interval: root.lingerMs
                repeat: false
            }

            Loader {
                active: host.wanted || lingerTimer.running

                sourceComponent: ShellSurface {
                    id: win

                    property bool entered: false
                    property bool animateGeometry: false
                    property bool grabReady: false

                    readonly property bool present: win.entered && host.wanted
                    readonly property var activePopup: present ? panelLoader.item : null
                    readonly property var displayPopup: panelLoader.item
                    readonly property real contentW: panelLoader.item?.implicitWidth ?? 0 //qmllint disable missing-property
                    readonly property real contentH: panelLoader.item?.implicitHeight ?? 0 //qmllint disable missing-property

                    property real lastW: 0
                    property real lastH: 0

                    readonly property real padding: displayPopup?.padding ?? Utils.s(Tokens.spacing.normal) //qmllint disable missing-property
                    readonly property real edgeMargin: displayPopup?.edgeMargin ?? Utils.s(Tokens.spacing.normal) //qmllint disable missing-property
                    readonly property real screenW: host.modelData.width
                    readonly property real screenH: host.modelData.height
                    readonly property real maxContentW: Math.max(0, screenW - 2 * (edgeMargin + padding))
                    readonly property real popupW: Math.min(contentW > 0 ? contentW : lastW, maxContentW) + padding * 2
                    readonly property real popupH: (contentH > 0 ? contentH : lastH) + padding * 2
                    readonly property int barPosition: GlobalState.barPosition
                    readonly property real barSpace: Cache.bar.autohide ? Utils.s(Cache.bar.height) : Tokens.realBarSpace //qmllint disable missing-property
                    readonly property int alignment: displayPopup?.alignment ?? PanelPosition.Center
                    readonly property bool alignLeft: alignment === PanelPosition.Left || alignment === PanelPosition.TopLeft || alignment === PanelPosition.BottomLeft
                    readonly property bool alignRight: alignment === PanelPosition.Right || alignment === PanelPosition.TopRight || alignment === PanelPosition.BottomRight
                    readonly property bool alignTop: alignment === PanelPosition.Top || alignment === PanelPosition.TopLeft || alignment === PanelPosition.TopRight
                    readonly property bool alignBottom: alignment === PanelPosition.Bottom || alignment === PanelPosition.BottomLeft || alignment === PanelPosition.BottomRight
                    readonly property real leftInset: barPosition === BarPosition.Left ? barSpace : 0
                    readonly property real rightInset: barPosition === BarPosition.Right ? barSpace : 0
                    readonly property real topInset: barPosition === BarPosition.Top ? barSpace : 0
                    readonly property real bottomInset: barPosition === BarPosition.Bottom ? barSpace : 0
                    readonly property real minX: edgeMargin + leftInset
                    readonly property real maxX: screenW - popupW - edgeMargin - rightInset
                    readonly property real minY: edgeMargin + topInset
                    readonly property real maxY: screenH - popupH - edgeMargin - bottomInset
                    readonly property real alignedX: alignLeft ? minX : (alignRight ? maxX : (screenW - popupW + leftInset - rightInset) / 2)
                    readonly property real alignedY: alignTop ? minY : (alignBottom ? maxY : (screenH - popupH + topInset - bottomInset) / 2)
                    readonly property real targetX: present ? Math.round(Math.max(minX, Math.min(maxX, alignedX))) : closingX
                    readonly property real targetY: present ? Math.round(Math.max(minY, Math.min(maxY, alignedY))) : closingY

                    property real closingX: 0
                    property real closingY: 0
                    property real lastX: 0
                    property real lastY: 0

                    function focusPopupContent(): void {
                        if (!present)
                            return;
                        if (panelLoader.item) {
                            panelLoader.item.forceActiveFocus();//qmllint disable missing-property
                        } else
                            focusScope.forceActiveFocus();
                    }

                    screen: host.modelData
                    name: `panelhost:${screen.name}`
                    color: Colors.transparent
                    exclusionMode: ExclusionMode.Ignore
                    focusable: true
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: present ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

                    mask: Region {
                        item: maskItem
                    }

                    Component.onCompleted: Qt.callLater(() => {
                        win.entered = true;
                    })

                    onContentWChanged: if (present && contentW > 0)
                        lastW = contentW
                    onContentHChanged: if (present && contentH > 0)
                        lastH = contentH

                    onPresentChanged: {
                        animateGeometry = false;
                        if (present) {
                            animDelay.restart();
                            grabDelay.restart();
                            Qt.callLater(() => win.focusPopupContent());
                        } else {
                            closingX = lastX;
                            closingY = lastY;
                            animDelay.stop();
                            grabDelay.stop();
                            grabReady = false;
                        }
                    }

                    onLastXChanged: if (present)
                        closingX = lastX
                    onLastYChanged: if (present)
                        closingY = lastY

                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }

                    Timer {
                        id: animDelay

                        interval: 50
                        repeat: false
                        onTriggered: win.animateGeometry = win.present
                    }

                    Timer {
                        id: grabDelay

                        interval: 30
                        repeat: false
                        onTriggered: win.grabReady = win.present
                    }

                    HyprlandFocusGrab {
                        active: win.grabReady
                        windows: [win]
                        onCleared: if (win.present)
                            PanelService.requestClose()
                    }

                    Item {
                        id: maskItem

                        x: card.x
                        y: card.y
                        width: win.present ? card.width : 0
                        height: win.present ? card.height : 0
                    }

                    ShadowBox {
                        visible: (win.displayPopup?.showShadow ?? true) && card.opacity > 0
                        radius: card.radius
                        x: card.x
                        y: card.y
                        width: card.width
                        height: card.height
                        opacity: card.opacity
                        scale: card.scale
                    }

                    Background {
                        id: card

                        x: win.targetX
                        y: win.targetY
                        width: win.popupW
                        height: win.popupH

                        transformOrigin: win.alignBottom ? (win.alignLeft ? Item.BottomLeft : (win.alignRight ? Item.BottomRight : Item.Bottom)) : (win.alignTop ? (win.alignLeft ? Item.TopLeft : (win.alignRight ? Item.TopRight : Item.Top)) : (win.alignLeft ? Item.Left : (win.alignRight ? Item.Right : Item.Center)))

                        onXChanged: if (win.present)
                            win.lastX = x
                        onYChanged: if (win.present)
                            win.lastY = y

                        Binding on showCondition {
                            value: win.present
                        }

                        Binding on animateGeometry {
                            value: win.animateGeometry
                        }

                        FocusScope {
                            id: focusScope

                            anchors.fill: parent
                            focus: win.present
                            clip: true

                            Keys.onEscapePressed: event => {
                                event.accepted = true;
                                PanelService.requestClose();
                            }

                            Loader {
                                id: panelLoader

                                x: win.padding
                                y: win.padding
                                active: win.present || card.opacity > 0
                                sourceComponent: root.componentFor(host.wanted ? PanelService.current : host.lastPopupId)
                                onLoaded: if (win.present)
                                    Qt.callLater(() => win.focusPopupContent())
                            }
                        }
                    }
                }
            }
        }
    }
}
