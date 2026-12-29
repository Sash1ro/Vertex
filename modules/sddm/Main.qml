pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

Item {
    id: root

    width: 1920
    height: 1080

    // ───────────── animation presets (Fade / Settle / Reposition) ─────────────
    component Fade: NumberAnimation {
        duration: 350
        easing.type: Easing.OutCubic
    }
    component Settle: NumberAnimation {
        duration: 900
        easing.type: Easing.OutQuart
    }
    component Reposition: NumberAnimation {
        duration: 550
        easing.type: Easing.OutExpo
    }

    // ───────────── config helpers ─────────────
    function cfg(key, def) {
        const v = config[key];
        return (v === undefined || v === null || String(v) === "") ? def : v;
    }
    function cfgBool(key, def) {
        return String(cfg(key, def)) === "true";
    }
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    // same scaling as the shell: only the "scale" setting
    readonly property real k: Number(cfg("scale", 1))

    function s(v) {
        return Math.round(v * k);
    }
    function round(h) {
        return Math.min(h / 2, s(Number(cfg("rounding", 17))));
    }

    readonly property color textColor: cfg("textColor", "#e6e1e9")
    readonly property color altTextColor: cfg("altTextColor", "#cac4cf")
    readonly property color surfaceColor: cfg("surfaceColor", "#211f26")
    readonly property color accentColor: cfg("accentColor", "#cfbcff")
    readonly property color errorColor: cfg("errorColor", "#ffb4ab")
    readonly property color scrimColor: cfg("scrimColor", "#000000")
    readonly property string fontFamily: cfg("font", "")
    readonly property bool use24h: cfgBool("clock24h", "true")
    readonly property string avatarSource: cfg("avatar", "")

    // ───────────── state (same model as the Quickshell lockscreen) ─────────────
    readonly property string bgSource: cfg("background", "")
    readonly property bool wallpaperReady: bgSource === "" || wallpaper.status === Image.Ready || wallpaper.status === Image.Error
    property bool started: false
    readonly property bool shown: wallpaperReady && started && !exiting

    property bool inputReady: false
    property bool exiting: false
    property bool unlocking: false
    property bool showFail: false

    // users / sessions
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property string userName: ""
    property string userRealName: ""
    property string userIcon: ""
    readonly property int userCount: userRepeater.count
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string sessionName: ""
    readonly property int sessionCount: sessionRepeater.count

    function showInput() {
        if (exiting || !shown)
            return;
        inputReady = true;
        focusPassword();
    }

    function hideInput() {
        if (unlocking)
            return;
        inputReady = false;
        passwordInput.text = "";
        manualUser.text = "";
        powerRow.cancel();
        root.forceActiveFocus();
    }

    function focusPassword() {
        if (root.userCount === 0 && manualUser.text.length === 0)
            manualUser.forceActiveFocus();
        else
            passwordInput.forceActiveFocus();
    }

    function submit() {
        const user = root.userCount > 0 ? root.userName : manualUser.text;
        if (passwordInput.text.length === 0 || user.length === 0 || root.unlocking)
            return;
        root.unlocking = true;
        root.showFail = false;
        sddm.login(user, passwordInput.text, root.sessionIndex);
    }

    function cycleUser(step) {
        if (userCount < 2)
            return;
        userIndex = (userIndex + step + userCount) % userCount;
        passwordInput.text = "";
        showFail = false;
        focusPassword();
    }

    function cycleSession() {
        if (sessionCount < 2)
            return;
        sessionIndex = (sessionIndex + 1) % sessionCount;
    }

    focus: true
    Component.onCompleted: {
        root.forceActiveFocus();
        startTimer.start();
    }

    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) {
            if (root.inputReady)
                root.hideInput();
            e.accepted = true;
            return;
        }
        if (!root.inputReady) {
            root.showInput();
            if (root.inputReady && e.text.length > 0 && e.text >= " ") {
                const f = root.userCount > 0 ? passwordInput : manualUser;
                f.insert(f.cursorPosition, e.text);
            }
            e.accepted = true;
        }
    }

    // ───────────── SDDM signals ─────────────
    Connections {
        target: sddm

        function onLoginSucceeded() {
            root.unlocking = false;
            root.inputReady = false;
            root.exiting = true;
        }

        function onLoginFailed() {
            root.unlocking = false;
            root.showFail = true;
            passwordInput.text = "";
            shakeAnim.restart();
            root.focusPassword();
        }
    }

    // ───────────── hidden model readers ─────────────
    Item {
        visible: false

        Repeater {
            id: userRepeater

            model: userModel

            delegate: Item {
                id: userDel

                required property int index
                required property string name
                required property string realName
                required property string icon

                function push() {
                    if (index === root.userIndex) {
                        root.userName = name;
                        root.userRealName = realName;
                        root.userIcon = icon;
                    }
                }

                Component.onCompleted: push()

                Connections {
                    target: root

                    function onUserIndexChanged() {
                        userDel.push();
                    }
                }
            }
        }

        Repeater {
            id: sessionRepeater

            model: sessionModel

            delegate: Item {
                id: sessDel

                required property int index
                required property string name

                function push() {
                    if (index === root.sessionIndex)
                        root.sessionName = name;
                }

                Component.onCompleted: push()

                Connections {
                    target: root

                    function onSessionIndexChanged() {
                        sessDel.push();
                    }
                }
            }
        }
    }

    // ───────────── timers ─────────────
    Timer {
        id: startTimer

        interval: 60
        onTriggered: root.started = true
    }

    Timer {
        interval: Number(root.cfg("idleHideMs", 10000))
        running: root.inputReady && passwordInput.text.length === 0 && manualUser.text.length === 0 && !root.unlocking
        onTriggered: root.hideInput()
    }

    Timer {
        id: clockTimer

        property date now: new Date()

        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: now = new Date()
    }

    // ───────────── background ─────────────
    Rectangle {
        anchors.fill: parent
        color: root.cfg("fallbackBackground", "#141218")
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.showInput()
    }

    Item {
        id: wallLayer

        anchors.fill: parent
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1.0 : 1.06
        visible: opacity > 0

        Behavior on opacity {
            Fade {}
        }
        Behavior on scale {
            Settle {}
        }

        Image {
            id: wallpaper

            anchors.fill: parent
            source: root.bgSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            visible: false
        }

        MultiEffect {
            source: wallpaper
            anchors.fill: wallpaper
            autoPaddingEnabled: false
            visible: wallpaper.status === Image.Ready

            blurEnabled: true
            blurMax: Number(root.cfg("blurMax", 64))
            blur: root.shown ? Number(root.cfg("blur", 1.0)) : 0.0

            Behavior on blur {
                Settle {}
            }
        }

        Rectangle {
            anchors.fill: parent
            color: root.scrimColor
            opacity: root.inputReady ? 0.55 : 0.35

            Behavior on opacity {
                Fade {}
            }
        }
    }

    // ───────────── content ─────────────
    Item {
        id: content

        anchors.fill: parent
        opacity: root.shown ? 1 : 0
        visible: opacity > 0

        transform: Translate {
            y: root.shown ? 0 : root.s(24)

            Behavior on y {
                Reposition {}
            }
        }

        Behavior on opacity {
            Fade {}
        }

        // ── clock ──
        Column {
            id: clockBlock

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: root.inputReady ? -root.height * 0.24 : -root.height * 0.04
            spacing: root.s(2)

            Behavior on anchors.verticalCenterOffset {
                Reposition {}
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(clockTimer.now, root.use24h ? "HH:mm" : "h:mm AP")
                color: root.textColor
                font.family: root.fontFamily
                font.pixelSize: root.s(120)
                scale: root.inputReady ? 100 / 120 : 1
                transformOrigin: Item.Bottom

                Behavior on scale {
                    Reposition {}
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: {
                    const d = Qt.formatDate(clockTimer.now, root.cfg("dateFormat", "dddd d MMMM"));
                    return root.cfgBool("lowercaseDate", "false") ? d.toLowerCase() : d;
                }
                color: root.altTextColor
                font.family: root.fontFamily
                font.pixelSize: root.s(16)
            }
        }

        // ── login card ──
        Column {
            id: loginCard

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: root.inputReady ? root.height * 0.06 : root.height * 0.10
            spacing: root.s(14)

            opacity: root.inputReady ? 1 : 0
            enabled: root.inputReady
            visible: opacity > 0

            Behavior on opacity {
                Fade {}
            }
            Behavior on anchors.verticalCenterOffset {
                Reposition {}
            }

            // avatar
            Item {
                id: avatar

                anchors.horizontalCenter: parent.horizontalCenter
                width: root.s(84)
                height: width

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: root.surfaceColor
                    border.width: root.s(2)
                    border.color: root.alpha(root.accentColor, 0.5)
                }

                Text {
                    anchors.centerIn: parent
                    visible: avatarImg.status !== Image.Ready
                    text: (root.userRealName || root.userName || "?").charAt(0).toUpperCase()
                    color: root.accentColor
                    font.family: root.fontFamily
                    font.pixelSize: root.s(34)
                    font.bold: true
                }

                Image {
                    id: avatarImg

                    anchors.fill: parent
                    source: root.avatarSource.length > 0 ? root.avatarSource : root.userIcon.length > 0 ? (root.userIcon.startsWith("/") ? "file://" + root.userIcon : root.userIcon) : ""
                    sourceSize: Qt.size(width * 2, height * 2)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    visible: false
                }

                Item {
                    id: avatarMask

                    anchors.fill: parent
                    layer.enabled: true
                    layer.smooth: true
                    visible: false

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "black"
                    }
                }

                MultiEffect {
                    anchors.fill: avatarImg
                    source: avatarImg
                    visible: avatarImg.status === Image.Ready
                    maskEnabled: true
                    maskSource: avatarMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }
            }

            // username (+ user switcher)
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.s(10)
                visible: root.userCount > 0

                Text {
                    visible: root.userCount > 1
                    text: "‹"
                    color: root.altTextColor
                    font.pixelSize: root.s(20)
                    anchors.verticalCenter: parent.verticalCenter

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.cycleUser(-1)
                    }
                }

                Text {
                    text: root.userRealName.length > 0 ? root.userRealName : root.userName
                    color: root.textColor
                    font.family: root.fontFamily
                    font.pixelSize: root.s(15)
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    visible: root.userCount > 1
                    text: "›"
                    color: root.altTextColor
                    font.pixelSize: root.s(20)
                    anchors.verticalCenter: parent.verticalCenter

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.cycleUser(1)
                    }
                }
            }

            // manual username (only when SDDM exposes no users)
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.userCount === 0
                width: root.s(260)
                height: root.s(38)
                radius: root.round(height)
                color: root.alpha(root.surfaceColor, 0.75)
                border.width: 1
                border.color: manualUser.activeFocus ? root.alpha(root.accentColor, 0.8) : root.alpha(root.textColor, 0.12)

                Behavior on border.color {
                    ColorAnimation {
                        duration: 200
                    }
                }

                TextInput {
                    id: manualUser

                    anchors.fill: parent
                    anchors.leftMargin: root.s(16)
                    anchors.rightMargin: root.s(16)
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: TextInput.AlignHCenter
                    color: root.textColor
                    selectionColor: root.accentColor
                    font.family: root.fontFamily
                    font.pixelSize: root.s(13)
                    clip: true
                    KeyNavigation.tab: passwordInput
                    onAccepted: passwordInput.forceActiveFocus()
                    Keys.onEscapePressed: root.hideInput()
                }

                Text {
                    anchors.centerIn: parent
                    visible: manualUser.text.length === 0
                    text: qsTr("username...")
                    color: root.alpha(root.altTextColor, 0.6)
                    font.family: root.fontFamily
                    font.pixelSize: root.s(13)
                }
            }

            // password field
            Rectangle {
                id: passwordField

                anchors.horizontalCenter: parent.horizontalCenter
                width: root.s(260)
                height: root.s(38)
                radius: root.round(height)
                color: root.alpha(root.surfaceColor, 0.75)
                border.width: 1
                border.color: root.showFail ? root.alpha(root.errorColor, 0.8) : passwordInput.activeFocus ? root.alpha(root.accentColor, 0.8) : root.alpha(root.textColor, 0.12)

                Behavior on border.color {
                    ColorAnimation {
                        duration: 200
                    }
                }

                transform: Translate {
                    id: shakeTr
                }

                SequentialAnimation {
                    id: shakeAnim

                    NumberAnimation {
                        target: shakeTr
                        property: "x"
                        to: -root.s(10)
                        duration: 50
                    }
                    NumberAnimation {
                        target: shakeTr
                        property: "x"
                        to: root.s(10)
                        duration: 70
                    }
                    NumberAnimation {
                        target: shakeTr
                        property: "x"
                        to: -root.s(7)
                        duration: 70
                    }
                    NumberAnimation {
                        target: shakeTr
                        property: "x"
                        to: root.s(5)
                        duration: 70
                    }
                    NumberAnimation {
                        target: shakeTr
                        property: "x"
                        to: 0
                        duration: 60
                    }
                }

                TextInput {
                    id: passwordInput

                    anchors.fill: parent
                    anchors.leftMargin: root.s(36)
                    anchors.rightMargin: root.s(36)
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: TextInput.AlignHCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    passwordMaskDelay: 0
                    enabled: !root.unlocking
                    color: root.textColor
                    selectionColor: root.accentColor
                    font.family: root.fontFamily
                    font.pixelSize: root.s(13)
                    font.letterSpacing: root.s(2)
                    clip: true

                    onAccepted: root.submit()
                    onTextChanged: if (text.length > 0)
                        root.showFail = false
                    Keys.onEscapePressed: root.hideInput()
                }

                Text {
                    anchors.centerIn: parent
                    visible: passwordInput.text.length === 0
                    text: root.showFail ? qsTr("wrong password") : qsTr("password...")
                    color: root.showFail ? root.errorColor : root.alpha(root.altTextColor, 0.6)
                    font.family: root.fontFamily
                    font.pixelSize: root.s(13)
                }

                Canvas {
                    id: spinner

                    anchors.right: parent.right
                    anchors.rightMargin: root.s(12)
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.s(16)
                    height: width
                    visible: root.unlocking

                    onPaint: {
                        const c = getContext("2d");
                        c.reset();
                        c.lineWidth = Math.max(2, root.s(2));
                        c.lineCap = "round";
                        c.strokeStyle = root.accentColor;
                        c.beginPath();
                        c.arc(width / 2, height / 2, width / 2 - c.lineWidth, 0, Math.PI * 1.4);
                        c.stroke();
                    }

                    RotationAnimator on rotation {
                        from: 0
                        to: 360
                        duration: 900
                        loops: Animation.Infinite
                        running: spinner.visible
                    }
                }
            }

            // hints
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (typeof keyboard !== "undefined" && keyboard.capsLock) ? qsTr("caps lock is on") : qsTr("esc to cancel")
                color: (typeof keyboard !== "undefined" && keyboard.capsLock) ? root.errorColor : root.altTextColor
                font.family: root.fontFamily
                font.pixelSize: root.s(12)
                opacity: root.inputReady ? 0.6 : 0
                visible: opacity > 0

                Behavior on opacity {
                    Fade {}
                }
            }

            // power row (click once to arm, again to confirm)
            Row {
                id: powerRow

                property string armed: ""

                function cancel() {
                    armed = "";
                }
                function trigger(action) {
                    if (armed !== action) {
                        armed = action;
                        disarmTimer.restart();
                        return;
                    }
                    armed = "";
                    if (action === "suspend")
                        sddm.suspend();
                    else if (action === "reboot")
                        sddm.reboot();
                    else if (action === "poweroff")
                        sddm.powerOff();
                }

                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.s(8)

                Timer {
                    id: disarmTimer

                    interval: 3000
                    onTriggered: powerRow.armed = ""
                }

                Repeater {
                    model: [
                        {
                            id: "suspend",
                            label: qsTr("sleep"),
                            ok: sddm.canSuspend
                        },
                        {
                            id: "reboot",
                            label: qsTr("restart"),
                            ok: sddm.canReboot
                        },
                        {
                            id: "poweroff",
                            label: qsTr("shut down"),
                            ok: sddm.canPowerOff
                        }
                    ]

                    delegate: Rectangle {
                        id: pBtn

                        required property var modelData
                        readonly property bool isArmed: powerRow.armed === modelData.id

                        visible: modelData.ok
                        width: pLabel.implicitWidth + root.s(24)
                        height: root.s(28)
                        radius: root.round(height)
                        color: isArmed ? root.alpha(root.errorColor, 0.25) : pMouse.containsMouse ? root.alpha(root.textColor, 0.12) : root.alpha(root.surfaceColor, 0.55)
                        border.width: 1
                        border.color: isArmed ? root.alpha(root.errorColor, 0.7) : root.alpha(root.textColor, 0.08)

                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }

                        Text {
                            id: pLabel

                            anchors.centerIn: parent
                            text: pBtn.isArmed ? qsTr("confirm?") : pBtn.modelData.label
                            color: pBtn.isArmed ? root.errorColor : root.altTextColor
                            font.family: root.fontFamily
                            font.pixelSize: root.s(12)
                        }

                        MouseArea {
                            id: pMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: powerRow.trigger(pBtn.modelData.id)
                        }
                    }
                }
            }
        }

        // ── session selector (bottom-left) ──
        Rectangle {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: root.s(24)
            visible: root.sessionName.length > 0
            width: sessText.implicitWidth + root.s(26)
            height: root.s(28)
            radius: root.round(height)
            color: sessMouse.containsMouse ? root.alpha(root.textColor, 0.12) : root.alpha(root.surfaceColor, 0.45)
            border.width: 1
            border.color: root.alpha(root.textColor, 0.08)

            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }

            Text {
                id: sessText

                anchors.centerIn: parent
                text: root.sessionName + (root.sessionCount > 1 ? "  ›" : "")
                color: root.altTextColor
                font.family: root.fontFamily
                font.pixelSize: root.s(12)
            }

            MouseArea {
                id: sessMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.cycleSession()
            }
        }
    }
}
