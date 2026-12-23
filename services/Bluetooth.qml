pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

Singleton {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool adapterEnabled: adapter?.state === BluetoothAdapterState.Enabled
    readonly property bool adapterBlocked: adapter?.state === BluetoothAdapterState.Blocked
    readonly property bool adapterBusy: adapter?.state === BluetoothAdapterState.Enabling || adapter?.state === BluetoothAdapterState.Disabling
    readonly property bool adapterScanning: adapter?.discovering ?? false

    readonly property var allDevices: Bluetooth.devices?.values ?? []
    readonly property var connectedDevices: allDevices.filter(d => d.connected)
    readonly property var pairedDevices: allDevices.filter(d => d.paired && !d.connected)
    readonly property var availableDevices: allDevices.filter(d => !d.paired && !d.connected && d.name && d.name !== d.address)

    readonly property bool adapterConnected: connectedDevices.length > 0

    property int postPairDelay: 1500
    property int failureDisplayMs: 5000

    property int scanRequests: 0

    property BluetoothDevice pendingPair: null
    property BluetoothDevice pendingConnectCheck: null
    property BluetoothDevice pairFailed: null
    property BluetoothDevice connectFailed: null

    function acquireScan(): void {
        scanRequests++;
        if (scanRequests === 1)
            startSearch();
    }

    function releaseScan(): void {
        scanRequests = Math.max(0, scanRequests - 1);
        if (scanRequests === 0)
            stopSearch();
    }

    function startSearch(): void {
        if (adapter && adapterEnabled && !adapter.discovering)
            adapter.discovering = true;
    }

    function stopSearch(): void {
        if (adapter?.discovering)
            adapter.discovering = false;
    }

    function toggleBluetooth(): void {
        if (!adapter || adapterBusy)
            return;
        if (adapterBlocked) {
            unblock.running = true;
            return;
        }
        adapter.enabled = !adapterEnabled;
    }

    function deviceConnecting(dev: BluetoothDevice): bool {
        return dev?.state === BluetoothDeviceState.Connecting;
    }

    function deviceBusy(dev: BluetoothDevice): bool {
        if (!dev)
            return false;
        return dev.pairing || dev.state === BluetoothDeviceState.Connecting || dev.state === BluetoothDeviceState.Disconnecting;
    }

    function clearFailures(dev: BluetoothDevice): void {
        if (pairFailed === dev)
            pairFailed = null;
        if (connectFailed === dev)
            connectFailed = null;
    }

    function toggleDevice(dev: BluetoothDevice): void {
        if (!dev || deviceBusy(dev))
            return;
        clearFailures(dev);

        if (dev.connected)
            dev.disconnect();
        else if (dev.paired)
            safeConnect(dev);
        else
            pairDevice(dev);
    }

    function safeConnect(dev: BluetoothDevice): void {
        if (!dev || dev.connected || deviceBusy(dev))
            return;
        pendingConnectCheck = dev;
        connectGuard.restart();
        dev.connect();
    }

    function pairDevice(dev: BluetoothDevice): void {
        if (!dev || dev.paired || dev.pairing)
            return;
        dev.trusted = true;
        pendingPair = dev;
        dev.pair();
    }

    function forgetDevice(dev: BluetoothDevice): void {
        if (!dev)
            return;
        if (pendingPair === dev)
            pendingPair = null;
        if (pendingConnectCheck === dev)
            pendingConnectCheck = null;
        if (postPairTimer.dev === dev) {
            postPairTimer.stop();
            postPairTimer.dev = null;
        }
        clearFailures(dev);
        dev.forget();
    }

    function getBluetoothIcon(): string {
        if (!adapter || adapterBlocked)
            return "bluetooth_disabled";
        if (adapterBusy)
            return "settings_bluetooth";
        if (!adapterEnabled)
            return "bluetooth_disabled";
        if (adapterConnected)
            return "bluetooth_connected";
        return "bluetooth";
    }

    //qmllint disable missing-property
    function getDeviceIcon(dev: BluetoothDevice): string {
        const i = dev?.icon ?? "";
        if (i.includes("headset") || i.includes("headphone"))
            return "headphones";
        if (i.startsWith("audio"))
            return "speaker";
        if (i.includes("mouse"))
            return "mouse";
        if (i.includes("keyboard"))
            return "keyboard";
        if (i.includes("gaming") || i.includes("joystick"))
            return "sports_esports";
        if (i.includes("phone"))
            return "smartphone";
        if (i.includes("computer"))
            return "computer";
        if (i.includes("watch"))
            return "watch";
        return "bluetooth";
    }
    //qmllint enable missing-property

    function getDeviceStatus(dev: BluetoothDevice): string {
        if (!dev)
            return "";
        if (dev === pairFailed)
            return "Pairing failed";
        if (dev === connectFailed)
            return "Connection failed";
        if (dev.pairing)
            return "Pairing…";
        if (dev.state === BluetoothDeviceState.Connecting)
            return "Connecting…";
        if (dev.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting…";
        if (dev.connected)
            return dev.batteryAvailable ? `Connected · ${Math.round(dev.battery * 100)}%` : "Connected";
        if (dev.paired)
            return "Paired";
        return "";
    }

    function getDeviceFail(dev: BluetoothDevice): bool {
        if (!dev)
            return "";
        if (dev === pairFailed || dev === connectFailed)
            return true;
        return false;
    }

    onAdapterScanningChanged: {
        if (adapterScanning && scanRequests === 0)
            stopSearch();
    }

    onAdapterEnabledChanged: {
        if (adapterEnabled && scanRequests > 0)
            startSearch();
        else if (!adapterEnabled)
            stopSearch();
    }

    Connections {
        function onPairedChanged() {
            const dev = root.pendingPair;
            if (!dev?.paired)
                return;
            root.pendingPair = null;
            postPairTimer.dev = dev;
            postPairTimer.restart();
        }

        function onPairingChanged() {
            const dev = root.pendingPair;
            if (dev && !dev.pairing && !dev.paired) {
                root.pendingPair = null;
                root.pairFailed = dev;
                pairFailedTimer.restart();
            }
        }

        target: root.pendingPair
    }

    Timer {
        id: postPairTimer

        property BluetoothDevice dev: null

        interval: root.postPairDelay
        onTriggered: {
            root.safeConnect(dev);
            dev = null;
        }
    }

    Connections {
        function onStateChanged() {
            const dev = root.pendingConnectCheck;
            if (!dev || dev.state === BluetoothDeviceState.Connecting)
                return;
            root.pendingConnectCheck = null;
            connectGuard.stop();
            if (!dev.connected) {
                root.connectFailed = dev;
                connectFailedTimer.restart();
            }
        }

        target: root.pendingConnectCheck
    }

    Timer {
        id: connectGuard

        interval: 15000
        onTriggered: {
            const dev = root.pendingConnectCheck;
            root.pendingConnectCheck = null;
            if (dev && !dev.connected) {
                root.connectFailed = dev;
                connectFailedTimer.restart();
            }
        }
    }

    Timer {
        id: pairFailedTimer

        interval: root.failureDisplayMs
        onTriggered: root.pairFailed = null
    }

    Timer {
        id: connectFailedTimer

        interval: root.failureDisplayMs
        onTriggered: root.connectFailed = null
    }

    Process {
        id: unblock

        command: ["rfkill", "unblock", "bluetooth"]
        stderr: StdioCollector {
            onStreamFinished: if (text.length > 0)
                console.warn("rfkill:", text)
        }
        onExited: code => {
            if (code === 0 && root.adapter)
                root.adapter.enabled = true;
        }
    }
}
