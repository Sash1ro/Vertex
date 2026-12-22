pragma Singleton

import QtQuick
import qs.services

QtObject {
    readonly property bool gameModeActive: HyprlandService.gameModeActive
    property real speed: gameModeActive ? 0 : 1
    readonly property bool instant: gameModeActive || !(speed > 0)

    readonly property int outMs: ms(70)           // quick exhale
    readonly property int inMs: ms(190)           // soft arrival
    readonly property int fadeMs: ms(220)         // opacity / colour changes
    readonly property int fastFadeMs: ms(120)     // opacity / colour changes
    readonly property int glideMs: ms(320)        // things sliding to a new place
    readonly property int popMs: ms(260)          // gentle overshoot
    readonly property int fastPopMs: ms(120)      // gentle overshoot
    readonly property int stretchLeadMs: ms(190)  // leading edge of a stretch
    readonly property int stretchTrailMs: ms(380) // trailing edge of a stretch
    readonly property int moveMs: ms(280)         // popups / panels changing position
    readonly property int resizeMs: ms(240)       // popups / panels changing size
    readonly property int revealMs: ms(200)       // popups appearing / disappearing
    readonly property real drift: Utils.s(4)      // px an element rises while arriving (scale it with Utils.s)

    function ms(base: int): int {
        return instant ? 0 : Math.round(base / speed);
    }
}
