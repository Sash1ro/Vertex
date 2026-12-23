pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services

ConnectivityMenu {
    id: root

    title: "Bluetooth"
    service: Bluetooth
    powered: Bluetooth.adapterEnabled
    scanning: false //full scan all time

    offIcon: "bluetooth_disabled"
    offText: "Bluetooth disabled"
    emptyIcon: "search_off"
    emptyText: "No device detected"

    onPowerToggled: Bluetooth.toggleBluetooth()

    model: ScriptModel {
        values: {
            const known = Bluetooth.allDevices.filter(d => d.paired || d.connected);
            return [...known, ...Bluetooth.availableDevices];
        }
    }

    delegate: DeviceRow {
        id: row

        required property var modelData

        icon: Bluetooth.getDeviceIcon(modelData)
        name: modelData.name || modelData.address
        status: Bluetooth.getDeviceStatus(modelData)
        connected: modelData.connected
        busy: Bluetooth.deviceBusy(modelData)
        failed: Bluetooth.getDeviceFail(modelData)
        onClicked: Bluetooth.toggleDevice(row.modelData)
    }
}
