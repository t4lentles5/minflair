import QtQuick
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    property bool enableShadow: true
    property real radius: height / 2
    default property alias content: contentSlot.data

    Rectangle {
        id: shape

        anchors.fill: parent
        radius: root.radius
        color: Theme.bg
        antialiasing: true
        // Use the same alpha composition as Convex, only on the background.
        layer.enabled: root.visible && root.enableShadow && CompositorService.shadowsActive

        layer.effect: ConvexShadow {
        }

        Behavior on color {
            ColorAnimation {
                duration: Constants.animNormal
            }

        }

    }

    Item {
        id: contentSlot

        anchors.fill: parent
    }

}
