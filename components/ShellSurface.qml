pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import qs.config

PanelWindow { // qmllint disable uncreatable-type
    required property string name

    WlrLayershell.namespace: `${Config.shellName}:${name}`
    color: "transparent"
}
