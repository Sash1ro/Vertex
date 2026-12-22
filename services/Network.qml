pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    readonly property list<NetworkDevice> devices: Networking.devices?.values ?? []
    readonly property list<WifiDevice> wifiDevices: devices.filter(d => d.type === DeviceType.Wifi)
    readonly property list<WiredDevice> wiredDevices: devices.filter(d => d.type === DeviceType.Wired)

    readonly property WiredDevice currentWiredDevice: wiredDevices.find(d => isConnected(d)) ?? null
    readonly property Network currentWiredNetwork: currentWiredDevice?.network ?? null //qmllint disable unresolved-type
    readonly property bool wiredConnected: wiredDevices.some(d => isConnected(d))

    readonly property WifiDevice currentWifiDevice: wifiDevices[0] ?? null
    readonly property list<WifiNetwork> wifiNetworks: currentWifiDevice?.networks?.values ?? []
    readonly property WifiNetwork currentWifiNetwork: wifiNetworks.find(n => n.connected) ?? null
    readonly property bool currentWifiConnecting: isConnecting(currentWifiDevice)
    readonly property bool currentWifiDisconnecting: isDisconnecting(currentWifiDevice)

    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiConnected: wifiDevices.some(d => isConnected(d))

    readonly property bool haveInternet: Networking.connectivity === NetworkConnectivity.Full

    property int scanRequests: 0
    property bool searching: false
    property int searchingMs: 4000

    readonly property string currentWifiIcon: wifiEnabled && currentWifiNetwork ? wifiIcon(currentWifiNetwork.signalStrength, false) : "signal_wifi_off"

    function acquireScan(): void {
        scanRequests++;
        startSearch();
    }

    function releaseScan(): void {
        scanRequests = Math.max(0, scanRequests - 1);
        if (scanRequests === 0)
            stopSearch();
    }

    function startSearch(): void {
        if (!wifiEnabled || !currentWifiDevice)
            return;
        searching = true;
        searchTimer.restart();
    }

    function stopSearch(): void {
        searchTimer.stop();
        searching = false;
    }

    function isConnected(deviceOrNet: var): bool {
        return deviceOrNet?.state === ConnectionState.Connected;
    }

    function isDisconnected(deviceOrNet: var): bool {
        return deviceOrNet?.state === ConnectionState.Disconnected;
    }

    function isConnecting(deviceOrNet: var): bool {
        return deviceOrNet?.state === ConnectionState.Connecting;
    }

    function isDisconnecting(deviceOrNet: var): bool {
        return deviceOrNet?.state === ConnectionState.Disconnecting;
    }

    function isSecure(net: WifiNetwork): bool {
        const s = net?.security;
        return s !== undefined && s !== WifiSecurityType.Open && s !== WifiSecurityType.Unknown;
    }

    function signalBars(strength: real): int {
        return strength > 0.8 ? 4 : strength > 0.55 ? 3 : strength > 0.3 ? 2 : strength > 0.05 ? 1 : 0;
    }

    function wifiIcon(strength: real, secure: bool): string {
        const open = ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar"];
        const locked = ["wifi_lock", "network_wifi_1_bar_locked", "network_wifi_2_bar_locked", "network_wifi_3_bar_locked", "network_wifi_locked"];
        return (secure ? locked : open)[signalBars(strength)];
    }

    function getWifiIcon(): string {
        return currentWifiIcon;
    }

    function getInternetIcon(): string {
        if (!haveInternet)
            return "public_off";
        if (wiredConnected)
            return "settings_ethernet";
        return currentWifiIcon;
    }

    function toggleWifi(): void {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function setWifiState(state = false): void {
        Networking.wifiEnabled = state;
    }

    onWifiEnabledChanged: {
        if (wifiEnabled && scanRequests > 0)
            startSearch();
        else if (!wifiEnabled)
            stopSearch();
    }

    onCurrentWifiDeviceChanged: {
        if (currentWifiDevice && scanRequests > 0)
            startSearch();
    }

    Binding {
        target: root.currentWifiDevice
        property: "scannerEnabled"
        value: root.scanRequests > 0 && root.wifiEnabled
        when: root.currentWifiDevice !== null
    }

    Timer {
        id: searchTimer

        interval: root.searchingMs
        repeat: false
        onTriggered: root.searching = false
    }
}
