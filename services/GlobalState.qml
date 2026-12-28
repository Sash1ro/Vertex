pragma Singleton

import QtQuick
import Quickshell
import qs.enums

PersistentProperties {
    id: root

    property bool ready: false
    property int barPosition: Bar.Top
    property bool settings: false
    property bool power: false
}
