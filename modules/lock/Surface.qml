pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.animations
import qs.components
import qs.config
import qs.services

Item {
    id: root

    required property Context context
    required property ShellScreen targetScreen
    required property bool lockStatus

    readonly property bool wallpaperReady: wallpaper.status === Image.Ready
    property bool captureTimedOut: false
    readonly property bool backdropReady: screencopy.hasContent || captureTimedOut
    readonly property bool shown: wallpaperReady && backdropReady && !exiting

    property bool inputReady: false
    property bool exiting: false

    signal exitFinished

    function showInput() {
        if (exiting || !shown)
            return;
        inputReady = true;
        passwordInput.focusText();
    }

    function hideInput() {
        inputReady = false;
        passwordInput.text = "";
        powerRow.cancel();
        root.forceActiveFocus();
    }

    function submit() {
        if (passwordInput.text.length === 0 || root.context.unlocking)
            return;
        root.context.currentText = passwordInput.text;
        root.context.unlock();
    }

    focus: true

    Keys.onPressed: e => {
        if (e.key === Qt.Key_Escape) {
            if (root.inputReady)
                root.hideInput();
            e.accepted = true;
            return;
        }
        if (!root.inputReady) {
            root.showInput();
            if (root.inputReady && e.text.length > 0 && e.text >= " ")
                passwordInput.textInput.insert(passwordInput.textInput.cursorPosition, e.text);
            e.accepted = true;
        }
    }

    TapHandler {
        onTapped: root.showInput()
    }

    Connections {
        function onPamSuccess() {
            root.inputReady = false;
            root.exiting = true;
            passwordInput.textInput.focus = false;
            root.focus = false;
            exitTimer.start();
        }

        function onShowFailChanged() {
            if (root.context.showFail) {
                passwordInput.text = "";
                passwordInput.shake();
                passwordInput.focusText();
            }
        }

        target: root.context
    }

    Timer {
        id: exitTimer

        interval: 450
        onTriggered: root.exitFinished()
    }

    Timer {
        interval: 500
        running: !screencopy.hasContent
        onTriggered: root.captureTimedOut = true
    }

    Timer {
        interval: 10000
        running: root.inputReady && passwordInput.text.length === 0 && !root.context.unlocking
        onTriggered: root.hideInput()
    }

    ScreencopyView {
        id: screencopy

        anchors.fill: parent
        captureSource: root.targetScreen
        live: false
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
            source: Cache.theme.wallpaper.path //qmllint disable missing-property
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
        }

        MultiEffect {
            source: wallpaper
            anchors.fill: wallpaper
            autoPaddingEnabled: false

            blurEnabled: true
            blurMax: 64
            blur: root.shown ? 1.0 : 0.0

            Behavior on blur {
                Settle {}
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Colors.scrim
            opacity: root.inputReady ? 0.55 : 0.35

            Behavior on opacity {
                Fade {}
            }
        }
    }

    Item {
        id: content

        anchors.fill: parent
        opacity: root.shown ? 1 : 0
        visible: opacity > 0

        transform: Translate {
            y: root.shown ? 0 : Utils.s(24)

            Behavior on y {
                Reposition {}
            }
        }

        Behavior on opacity {
            Fade {}
        }

        Column {
            id: clockBlock

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: root.inputReady ? -root.height * 0.24 : -root.height * 0.04
            spacing: Utils.s(2)
            scale: 1

            Behavior on anchors.verticalCenterOffset {
                Reposition {}
            }
            Behavior on scale {
                Reposition {}
            }

            SText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Time.time
                size: !root.inputReady ? Utils.s(120) : Utils.s(100)

                Behavior on size {
                    Reposition {}
                }
            }

            SText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Time.date
                size: Utils.s(16)
                alt: true
            }
        }

        Column {
            id: loginCard

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: root.inputReady ? root.height * 0.06 : root.height * 0.10
            spacing: Utils.s(14)

            opacity: root.inputReady ? 1 : 0
            enabled: root.inputReady
            visible: opacity > 0

            Behavior on opacity {
                Fade {}
            }
            Behavior on anchors.verticalCenterOffset {
                Reposition {}
            }

            Avatar {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Utils.s(84)
                height: width
            }

            SText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: SysInfo.username ?? ""
            }

            STextField {
                id: passwordInput

                anchors.horizontalCenter: parent.horizontalCenter
                enabled: !root.context.unlocking
                placeholder: root.context.showFail ? qsTr("wrong password") : qsTr("password...")
                secure: true
                busy: root.context.unlocking
                implicitWidth: Utils.s(300)

                onAccepted: root.submit()
                onTextChanged: if (text.length > 0)
                    root.context.showFail = false

                Keys.onEscapePressed: root.hideInput()
            }

            SText {
                id: escHint

                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("esc to cancel")
                size: Tokens.fontSize.medium //qmllint disable missing-property
                alt: true
                opacity: root.inputReady ? 0.6 : 0
                visible: opacity > 0

                Behavior on opacity {
                    Fade {}
                }
            }

            PowerRow {
                id: powerRow

                anchors.horizontalCenter: parent.horizontalCenter
            }
        }

        CompactMiniPlayer {
            visible: Media.isPlaying
            active: root.shown
            showBackground: true
            showBorder: true
            radius: Utils.s(Tokens.radius.normal) //qmllint disable missing-property
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: root.inputReady ? -2 * implicitHeight : Utils.s(70)
            anchors.bottom: parent.bottom

            Behavior on anchors.bottomMargin {
                Reposition {}
            }
        }
    }
}
