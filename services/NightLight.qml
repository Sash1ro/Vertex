pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root

    property real latitude: 48.85
    property real longitude: 2.35
    readonly property bool hasLocation: isValidLocation(latitude, longitude)

    property bool wanted: false
    readonly property bool active: sunset.running

    property bool restarting: false

    function toggle(): void {
        wanted = !wanted;
    }

    function isValidLocation(lat: real, lon: real): bool {
        return !isNaN(lat) && !isNaN(lon) && lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180;
    }

    function setLocation(lat: real, lon: real): void {
        if (!isValidLocation(lat, lon)) {
            Logger.warn("NightLight", "invalid location ignored:", lat, lon);
            return;
        }
        if (lat === latitude && lon === longitude)
            return;

        latitude = lat;
        longitude = lon;
        Logger.info("NightLight", "location set to", lat, lon);

        if (sunset.running) {
            restarting = true;
            Qt.callLater(() => root.restarting = false);
        }
    }

    onWantedChanged: Logger.info("NightLight", wanted ? "enabled" : "disabled")

    Component.onCompleted: {
        if (!hasLocation)
            Logger.warn("NightLight", "no valid location configured:", latitude, longitude);
    }

    Process {
        id: sunset

        command: ["wlsunset", "-l", String(root.latitude), "-L", String(root.longitude)]
        running: root.wanted && root.hasLocation && !root.restarting

        onStarted: Logger.success("NightLight", "wlsunset started at", root.latitude, root.longitude)
        onExited: Logger.info("NightLight", "wlsunset exited")
    }
}
