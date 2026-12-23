pragma ComponentBehavior: Bound

import QtQuick
import qs.animations
import qs.config
import qs.services

Rectangle {
    id: root

    property bool showCondition: true
    property bool animateGeometry: true

    visible: opacity > 0
    opacity: showCondition ? 1 : 0
    scale: showCondition ? 1 : 0.9
    radius: Utils.s(Tokens.radius.normal) //qmllint disable missing-property
    color: Colors.getBg()

    border {
        width: 1
        color: Colors.outline_variant
    }

    Behavior on opacity {
        Fade {}
    }

    Behavior on scale {
        Pop {}
    }

    Behavior on x {
        enabled: root.animateGeometry

        Reposition {}
    }

    Behavior on y {
        enabled: root.animateGeometry

        Reposition {}
    }

    Behavior on width {
        enabled: root.animateGeometry

        Resize {}
    }

    Behavior on height {
        enabled: root.animateGeometry

        Resize {}
    }
}
