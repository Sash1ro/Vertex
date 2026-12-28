//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma UseQApplication
//@ pragma DropExpensiveFonts

import QtQuick
import Quickshell
import qs.services
import qs.modules.background
import qs.modules.bar
import qs.modules.panels
import qs.modules.polkit
import qs.modules.power
import qs.modules.wifi
import qs.modules.windows

ShellRoot {
    id: shell

    Component.onCompleted: {
        Session.initShell();
    }

    Wallpaper {}
    BarsHost {}

    ShellPanelHost {} //Shell Panels
    PolkitWindow {} //Polkit popup
    PowerWindow {} //Power menu
    WifiPrompt {}

    //Floating windows
    Loader {
        active: GlobalState.settings
        sourceComponent: Settings {}
    }
}
