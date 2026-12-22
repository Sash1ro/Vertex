pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.animations
import qs.components
import qs.config
import qs.enums
import qs.services
import qs.modules.bar.popups
import qs.modules.bar.popups.media
import qs.modules.bar.popups.quicktoggles
import qs.modules.bar.popups.tray

ShellSurface {
    id: win

    required property ShellScreen targetScreen
    required property PanelWindow bar
    readonly property bool present: PopupService.open && PopupService.screenName === targetScreen.name
    readonly property bool cardVisible: present || card.opacity > 0

    property bool showBorder: true
    property bool showShadow: true
    property real gap: Utils.s(8)
    property real edgeMargin: Utils.s(8)
    property point barOrigin: Qt.point(0, 0)
    property int moveDuration: Motion.moveMs
    property real popDelay: 0.1
    property bool grabReady: false
    property real popupRadius: Utils.s(Tokens.radius.normal) //qmllint disable missing-property

    property bool switching: false
    property int shownId: PopupId.None

    readonly property var slotList: [calSlot, qickSlot, musicSlot, traySlot, trayMenuSlot, lyricsSlot]

    readonly property Slot activeSlot: slotList.find(s => s.slotId === shownId) ?? null
    readonly property real contentW: activeSlot?.item?.implicitWidth ?? 0 //qmllint disable missing-property
    readonly property real contentH: activeSlot?.item?.implicitHeight ?? 0 //qmllint disable missing-property
    readonly property real contentPadding: activeSlot?.item?.padding ?? 0 //qmllint disable missing-property

    property real lastW: 0
    property real lastH: 0

    property real targetW: 0
    property real targetH: 0

    property real targetX: 0
    property real targetY: 0
    property real anchorCenterX: 0
    property bool hasAnchorCenter: false

    function updateAnchorCenter(): void {
        const a = PopupService.anchor;
        if (!a) {
            hasAnchorCenter = false;
            return;
        }
        const p = a.mapToItem(null, 0, 0);
        anchorCenterX = barOrigin.x + p.x + a.width * 0.5;
        hasAnchorCenter = true;
    }

    function reposition(): void {
        if (!hasAnchorCenter && !present)
            return;
        if (!hasAnchorCenter) {
            targetX = (screen.width - targetW) * 0.5;
            targetY = (screen.height - targetH) * 0.5;
            return;
        }
        targetX = Math.round(Math.max(edgeMargin, Math.min(screen.width - targetW - edgeMargin, anchorCenterX - targetW * 0.5)));
        targetY = Math.round(bar.position === BarPosition.Bottom ? screen.height - (Tokens.realBarSpace + gap) - targetH : Tokens.realBarSpace + gap); //qmllint disable missing-property
    }

    function beginSwitch(): void {
        switching = true;
        switchEnd.restart();
    }

    screen: targetScreen
    name: "popups"

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: present ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    visible: true
    focusable: true

    onBarOriginChanged: if (present) {
        updateAnchorCenter();
        reposition();
    }

    onTargetWChanged: if (present)
        reposition()
    onTargetHChanged: if (present)
        reposition()

    onContentWChanged: if (contentW > 0)
        lastW = contentW
    onContentHChanged: if (contentH > 0)
        lastH = contentH

    onPresentChanged: {
        switching = false;
        switchEnd.stop();
        if (present) {
            updateAnchorCenter();
            reposition();
            Qt.callLater(() => win.activeSlot?.forceActiveFocus());
            grabDelay.restart();
        } else {
            grabDelay.stop();
            grabReady = false;
        }
    }

    mask: Region {
        item: maskItem
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Item {
        id: maskItem

        x: card.x
        y: card.y
        width: win.present ? card.width : 0
        height: win.present ? card.height : 0
    }

    Binding {
        target: win
        property: "targetW"
        value: Math.ceil((win.contentW > 0 ? win.contentW : win.lastW) + win.contentPadding * 2)
        when: win.present
        restoreMode: Binding.RestoreNone
    }

    Binding {
        target: win
        property: "targetH"
        value: Math.ceil((win.contentH > 0 ? win.contentH : win.lastH) + win.contentPadding * 2)
        when: win.present
        restoreMode: Binding.RestoreNone
    }

    Timer {
        id: grabDelay

        interval: 30
        repeat: false
        onTriggered: {
            if (win.present) {
                win.grabReady = true;
                win.activeSlot?.forceActiveFocus();
            }
        }
    }

    Timer {
        id: switchEnd

        interval: win.moveDuration + 50
        repeat: false
        onTriggered: win.switching = false
    }

    Connections {
        function onCurrentChanged() {
            if (PopupService.current === PopupId.None)
                return;
            if (win.present && win.grabReady && win.shownId !== PopupId.None && win.shownId !== PopupService.current)
                win.beginSwitch();
            win.shownId = PopupService.current;
        }

        target: PopupService
    }

    Connections {
        function onShown() {
            if (win.grabReady)
                win.beginSwitch();
            win.updateAnchorCenter();
            win.reposition();
        }

        target: PopupService
        enabled: win.present
    }

    HyprlandFocusGrab {
        id: grab

        windows: [win, win.bar]
        active: win.grabReady
        onCleared: PopupService.requestClose()
    }

    ShadowBox {
        id: shadowBox

        visible: win.showShadow && card.opacity > 0
        radius: card.radius
        x: card.x
        y: card.y
        width: card.width
        height: card.height
        opacity: card.opacity
        scale: card.scale
    }

    Rectangle {
        id: card

        x: win.targetX
        y: win.targetY
        width: win.targetW
        height: win.targetH

        radius: win.popupRadius
        color: Colors.getBg()

        opacity: win.present ? 1 : 0
        scale: win.present ? 1 : 0.9
        transformOrigin: Item.Top

        Rectangle {
            id: clipMask

            anchors.fill: parent
            radius: card.radius
            visible: false
            layer.enabled: clipper.needsMask
        }

        Item {
            id: clipper

            readonly property bool needsMask: card.opacity > 0 && win.contentPadding <= 0

            anchors.fill: parent
            clip: true

            layer.enabled: needsMask
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: clipMask
            }

            Slot {
                id: calSlot

                slotId: PopupId.Calendar
                sourceComponent: CalendarP {}
            }

            Slot {
                id: qickSlot

                slotId: PopupId.QuickToggles
                sourceComponent: QuickToggles {}
            }

            Slot {
                id: musicSlot

                slotId: PopupId.Music
                sourceComponent: MiniPlayer {}
            }

            Slot {
                id: traySlot

                slotId: PopupId.Tray
                sourceComponent: TrayGrid {}
            }

            Slot {
                id: trayMenuSlot

                slotId: PopupId.TrayMenu
                sourceComponent: TrayMenu {}
            }

            Slot {
                id: lyricsSlot

                slotId: PopupId.Lyrics
                sourceComponent: LyricsPlayer {}
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: card.radius
            color: "transparent"

            border {
                width: win.showBorder ? 1 : 0
                color: Qt.alpha(Colors.outline_variant, 0.7)
            }
        }

        Behavior on opacity {
            Fade {}
        }
        Behavior on scale {
            Pop {}
        }

        Behavior on x {
            enabled: win.switching

            Reposition {}
        }
        Behavior on y {
            enabled: win.switching

            Reposition {}
        }
        Behavior on width {
            enabled: win.switching

            Resize {}
        }
        Behavior on height {
            enabled: win.switching

            Resize {}
        }
    }

    component Slot: Loader {
        id: slot

        required property int slotId
        readonly property bool isCurrent: win.shownId === slotId
        readonly property bool isOpen: win.present && isCurrent
        readonly property bool isShown: isCurrent && win.cardVisible
        readonly property ShellScreen targetScreen: win.targetScreen
        readonly property var wrapper: win

        onLoaded: item.slot = slot //qmllint disable missing-property

        x: slot.item?.padding ?? 0 //qmllint disable missing-property
        y: slot.item?.padding ?? 0 //qmllint disable missing-property

        active: true
        focus: isCurrent
        visible: isCurrent
        asynchronous: false
        transformOrigin: Item.Center
        clip: false

        onIsCurrentChanged: {
            pop.stop();
            if (!isCurrent)
                return;
            if (win.present)
                Qt.callLater(() => slot.forceActiveFocus());
            if (win.switching) {
                opacity = 0;
                scale = 0.8;
                pop.start();
            } else {
                opacity = 1;
                scale = 1;
            }
        }

        SequentialAnimation {
            id: pop

            PauseAnimation {
                duration: win.moveDuration * win.popDelay
            }

            ParallelAnimation {
                Fade {
                    target: slot
                    property: "opacity"
                    to: 1
                    duration: Motion.fastFadeMs
                }

                Pop {
                    target: slot
                    property: "scale"
                    to: 1
                    duration: Motion.fastPopMs
                }
            }
        }
    }
}
