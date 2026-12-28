pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.animations
import qs.components
import qs.config
import qs.services
import "./submenu"
import Quickshell.Services.UPower

PopupContent {
    id: root

    property string activeMenu: ""
    property int _lastMenuOrder: -1
    property int _switchDir: 0
    property Tile hoveredTile: null

    function _menuOrder(id: string): int {
        if (id === "wifi")
            return 0;
        if (id === "bluetooth")
            return 1;
        return -1;
    }

    function setActiveMenu(id: string): void {
        if (id === activeMenu)
            return;
        const next = _menuOrder(id);
        if (next >= 0 && _lastMenuOrder >= 0 && next !== _lastMenuOrder)
            _switchDir = next > _lastMenuOrder ? 1 : -1;
        else
            _switchDir = 0;
        _lastMenuOrder = next;
        activeMenu = id;
    }

    function toggleMenu(id: string): void {
        setActiveMenu(activeMenu === id ? "" : id);
    }

    padding: Utils.s(Tokens.spacing.medium) //qmllint disable missing-property
    implicitWidth: Utils.s(320)
    implicitHeight: layout.implicitHeight
    clip: true

    onIsShownChanged: {
        if (!isShown) {
            setActiveMenu("");
            hoveredTile = null;
        }
    }

    STooltip {
        anchorItem: root.hoveredTile
        active: root.isShown && root.hoveredTile !== null
        delay: 400
        timeout: 4000
        text: root.hoveredTile?.tooltipText ?? ""
    }

    ColumnLayout {
        id: layout

        spacing: Utils.s(Tokens.spacing.medium) //qmllint disable missing-property

        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

            SText {
                Layout.alignment: Qt.AlignVCenter
                text: Time.time
                bolder: true
                color: Colors.on_surface
            }

            SText {
                Layout.alignment: Qt.AlignVCenter
                text: SysInfo.username
                alt: true
                color: Colors.on_surface_variant
            }

            Item {
                Layout.fillWidth: true
            }

            IconButton {
                icon: "settings"
                iconSize: Tokens.iconSize.normal //qmllint disable missing-property
                iconColor: Colors.on_surface_variant
                rippleColor: Colors.on_surface_variant
                onLeftClicked: GlobalState.settings = !GlobalState.settings
            }

            IconButton {
                icon: "power_settings_new"
                iconSize: Tokens.iconSize.normal //qmllint disable missing-property
                iconColor: Colors.on_surface_variant
                rippleColor: Colors.on_surface_variant

                onLeftClicked: GlobalState.power = true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property
                uniformCellSizes: true

                Tile {
                    id: wifiTile

                    readonly property bool connecting: Network.currentWifiConnecting
                    readonly property bool disconnecting: Network.currentWifiDisconnecting
                    readonly property bool busy: connecting || disconnecting

                    property int frame: 0
                    readonly property var frames: disconnecting ? ["wifi", "wifi_2_bar", "wifi_1_bar"]   // bars draining
                    : ["wifi_1_bar", "wifi_2_bar", "wifi"]   // bars filling

                    name: "Wi-Fi"
                    icon: busy ? frames[frame] : Network.currentWifiIcon
                    enable: Network.wifiEnabled
                    status: Network.wifiEnabled ? (Network.currentWifiNetwork?.name ?? "Not connected") : "Off"
                    hasMenu: true
                    menuId: "wifi"
                    onLeftClicked: () => Network.toggleWifi()

                    Timer {
                        interval: 450
                        repeat: true
                        running: wifiTile.busy && root.isShown
                        onRunningChanged: wifiTile.frame = 0
                        onTriggered: wifiTile.frame = (wifiTile.frame + 1) % wifiTile.frames.length
                    }
                }

                Tile {
                    name: "Bluetooth"
                    icon: Bluetooth.getBluetoothIcon()
                    enable: Bluetooth.adapterEnabled
                    onLeftClicked: () => Bluetooth.toggleBluetooth()
                    status: enable ? "On" : "Off"
                    hasMenu: true
                    menuId: "bluetooth"
                }

                Tile {
                    name: "Do not disturb"
                    icon: "do_not_disturb_on"
                    status: enable ? "On" : "Off"
                    onLeftClicked: enable = !enable
                }

                Tile {
                    name: "NightLight"
                    icon: "bedtime"
                    enable: NightLight.active
                    onLeftClicked: () => NightLight.toggle()
                    status: enable ? "On" : "Off"
                }
            }

            Item {
                id: menuSlot

                readonly property Loader currentMenu: root.activeMenu === "wifi" ? wifiLoader : root.activeMenu === "bluetooth" ? bluetoothLoader : null
                readonly property bool expanded: currentMenu !== null

                Layout.fillWidth: true
                clip: true

                implicitHeight: currentMenu ? currentMenu.implicitHeight + layout.spacing : 0

                Behavior on implicitHeight {
                    enabled: root.isOpen

                    NumberAnimation {
                        duration: menuSlot.expanded ? Motion.resizeMs : (Motion.instant ? 0 : Math.round(Motion.resizeMs * 0.62))
                        easing.type: menuSlot.expanded ? Easing.OutQuart : Easing.OutCubic
                    }
                }

                SubMenu {
                    id: wifiLoader

                    menuId: "wifi"
                    sourceComponent: WifiSub {
                        shown: root.isOpen && wifiLoader.current
                    }
                }

                SubMenu {
                    id: bluetoothLoader

                    menuId: "bluetooth"
                    sourceComponent: BluetoothSub {
                        shown: root.isOpen && bluetoothLoader.current
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Utils.s(Tokens.spacing.small) //qmllint disable missing-property

            SettingsSlider {
                id: volumeSlider

                Layout.fillWidth: true
                icon: Audio.getVolumeIcon()
                disabled: Audio.sink?.audio?.muted ?? false
                onMoved: {
                    if (Audio.sink?.audio)
                        Audio.sink.audio.volume = value;
                }
                onMiddleClicked: {
                    if (Audio.sink?.audio)
                        Audio.sink.audio.muted = !Audio.sink.audio.muted;
                }

                Binding on value {
                    value: Audio.volume
                    when: !volumeSlider.interacting
                    restoreMode: Binding.RestoreNone
                }
            }

            SettingsSlider {
                id: micSlider

                Layout.fillWidth: true
                icon: Audio.getMicIcon()
                disabled: Audio.source?.audio?.muted ?? false
                onMoved: {
                    if (Audio.source?.audio)
                        Audio.source.audio.volume = value;
                }
                onMiddleClicked: {
                    if (Audio.source?.audio)
                        Audio.source.audio.muted = !Audio.source.audio.muted;
                }

                Binding on value {
                    value: Audio.micVolume
                    when: !micSlider.interacting
                    restoreMode: Binding.RestoreNone
                }
            }
        }

        SegmentSelector {
            id: perfBar

            Layout.fillWidth: true
            Layout.preferredHeight: Utils.s(42)
            color: Qt.alpha(Colors.surface_container_highest, Tokens.targetOpacity)
            radius: height / 2

            values: {
                const list = [
                    {
                        value: PowerProfile.PowerSaver,
                        label: "Power Saver",
                        icon: "nest_eco_leaf"
                    },
                    {
                        value: PowerProfile.Balanced,
                        label: "Balanced",
                        icon: "balance"
                    }
                ];
                if (PowerProfiles.hasPerformanceProfile)
                    list.push({
                        value: PowerProfile.Performance,
                        label: "Performance",
                        icon: "speed"
                    });
                return list;
            }

            current: PowerProfiles.profile
            onLeftClicked: val => PowerProfiles.profile = val
        }
    }

    component SubMenu: Loader {
        id: menu

        required property string menuId
        readonly property bool current: root.activeMenu === menuId
        property real slideX: 0
        property real slideY: -Utils.s(8)

        y: layout.spacing
        width: parent.width
        active: root.isOpen || opacity > 0
        asynchronous: false
        enabled: current
        opacity: 0
        visible: opacity > 0

        transform: Translate {
            x: menu.slideX
            y: menu.slideY
        }

        onCurrentChanged: {
            enterAnim.stop();
            exitAnim.stop();
            if (current) {
                if (root._switchDir !== 0) {
                    slideX = root._switchDir * Utils.s(14);
                    slideY = 0;
                } else {
                    slideX = 0;
                    slideY = -Utils.s(8);
                }
                enterAnim.start();
            } else {
                exitSlideX.to = root._switchDir !== 0 ? -root._switchDir * Utils.s(14) : 0;
                exitSlideY.to = root._switchDir !== 0 ? 0 : -Utils.s(6);
                exitAnim.start();
            }
        }

        ParallelAnimation {
            id: enterAnim

            SequentialAnimation {
                PauseAnimation {
                    duration: Motion.instant ? 0 : (root._switchDir !== 0 ? 20 : 35)
                }

                NumberAnimation {
                    target: menu
                    property: "opacity"
                    to: 1
                    duration: Motion.inMs
                    easing.type: Easing.OutCubic
                }
            }

            NumberAnimation {
                target: menu
                property: "slideX"
                to: 0
                duration: Motion.inMs
                easing.type: Easing.OutQuart
            }

            NumberAnimation {
                target: menu
                property: "slideY"
                to: 0
                duration: Motion.inMs
                easing.type: Easing.OutQuart
            }
        }

        ParallelAnimation {
            id: exitAnim

            NumberAnimation {
                target: menu
                property: "opacity"
                to: 0
                duration: Motion.instant ? 0 : 95
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                id: exitSlideX

                target: menu
                property: "slideX"
                to: 0
                duration: Motion.instant ? 0 : 120
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                id: exitSlideY

                target: menu
                property: "slideY"
                to: -Utils.s(6)
                duration: Motion.instant ? 0 : 120
                easing.type: Easing.OutCubic
            }
        }
    }

    component Tile: Rectangle {
        id: tile

        property string icon: "settings"
        property string name: ""
        property string status: ""
        property bool enable: false
        property bool hasMenu: false
        property string menuId: ""

        readonly property bool menuOpen: hasMenu && root.activeMenu === menuId
        readonly property string tooltipText: {
            let t = tile.name;
            if (tile.status !== "")
                t += " · " + tile.status;
            if (tile.hasMenu)
                t += "\nRight-click for options";
            return t;
        }

        signal leftClicked
        signal rightClicked

        Layout.fillWidth: true
        implicitHeight: Utils.s(52)
        radius: Utils.s(Tokens.radius.normal) //qmllint disable missing-property
        color: enable ? Colors.primary : Qt.alpha(Colors.surface_container_highest, Tokens.targetOpacity)
        scale: area.pressed ? 0.96 : 1

        Behavior on color {
            Tint {}
        }

        Behavior on scale {
            NumberAnimation {
                duration: Motion.instant ? 0 : 90
                easing.type: Easing.OutQuart
            }
        }

        SMArea {
            id: area

            anchors.fill: parent

            onContainsMouseChanged: {
                if (containsMouse)
                    root.hoveredTile = tile;
                else if (root.hoveredTile === tile)
                    root.hoveredTile = null;
            }

            onLeftClicked: tile.leftClicked()

            onRightClicked: {
                if (tile.hasMenu)
                    root.toggleMenu(tile.menuId);
                else
                    tile.rightClicked();
            }

            onPressed: mouse => ripple.trigger(mouse.x, mouse.y)
            onReleased: ripple.release()
            onCanceled: ripple.release()
        }

        Ripple {
            id: ripple

            hovered: area.containsMouse
        }

        TextIcon {
            anchors.centerIn: parent
            size: Tokens.iconSize.semiBig //qmllint disable missing-property
            text: tile.icon
            color: tile.enable ? Colors.on_primary : Colors.on_surface_variant
        }

        TextIcon {
            visible: tile.hasMenu
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Utils.s(2)
            size: Tokens.iconSize.normal //qmllint disable missing-property
            text: "expand_more"
            rotation: tile.menuOpen ? 180 : 0
            opacity: 0.7
            color: tile.enable ? Colors.on_primary : Colors.on_surface_variant

            Behavior on rotation {
                NumberAnimation {
                    duration: Motion.inMs
                    easing.type: Easing.OutQuart
                }
            }
        }
    }
}
