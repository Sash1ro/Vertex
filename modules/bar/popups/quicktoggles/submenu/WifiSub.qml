pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services

ConnectivityMenu {
    id: root

    title: "Wi-Fi"
    service: Network
    powered: Network.wifiEnabled
    scanning: Network.searching

    offIcon: "signal_wifi_off"
    offText: "Wi-Fi disabled"
    emptyIcon: "signal_wifi_bad"
    emptyText: "No Wi-Fi detected"

    onPowerToggled: checked => Network.setWifiState(checked)

    model: ScriptModel {
        values: Network.wifiNetworks.filter(n => n.name)
    }

    delegate: DeviceRow {
        id: row

        required property var modelData

        icon: Network.wifiIcon(modelData.signalStrength, Network.isSecure(modelData))
        name: modelData.name
        connected: modelData.connected
        busy: modelData.stateChanging
        status: busy ? (Network.isConnecting(modelData) ? "Connecting…" : "Disconnecting…") : connected ? "Connected" : Network.isSecure(modelData) ? "Secured" : "Open"

        onClicked: {
            if (row.modelData.connected)
                Network.disconnectWifi(modelData);
            else
                Network.connectWifi(modelData);
        }
    }
}
