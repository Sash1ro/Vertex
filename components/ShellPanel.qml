pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.enums
import qs.services

FocusScope {
    required property int popupId
    property int alignment: PanelPosition.Center
    property real padding: Utils.s(Tokens.spacing.normal) //qmllint disable missing-property
    property real edgeMargin: Utils.s(Tokens.spacing.normal) //qmllint disable missing-property
    property real popupRadius: Utils.s(Tokens.radius.normal) //qmllint disable missing-property
    property bool showBorder: true
    property bool showShadow: true
}
