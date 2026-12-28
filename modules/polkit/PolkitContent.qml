pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import Quickshell.Services.Polkit as Pl

AuthDialog {
    id: root

    readonly property Pl.AuthFlow flow: Polkit.flow
    readonly property string info: flow?.supplementaryMessage ?? ""

    function loadFlow(): void {
        if (!flow)
            return;
        iconName = flow.iconName;
        message = flow.message;
        showField = flow.isResponseRequired;
        reset();
    }

    active: Polkit.active
    canRespond: flow?.isResponseRequired ?? false
    secure: !(flow?.responseVisible ?? false)
    prompt: (flow?.inputPrompt ?? "").replace(/:\s*$/, "") //qmllint disable missing-property
    isError: info !== "" ? (flow?.supplementaryIsError ?? false) : (flow?.failed ?? false)
    messageText: info !== "" ? info : isError ? qsTr("Authentication failed, try again") : ""

    onFlowChanged: loadFlow()
    onCanRespondChanged: if (canRespond)
        showField = true
    onSubmitted: response => flow?.submit(response)
    onCancelled: Polkit.cancel()

    Component.onCompleted: loadFlow()
}
