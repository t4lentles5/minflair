import QtQuick
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    property bool enableShadow: true
    property real shadowWidth: width
    property real shadowHeight: height
    property real radius: height / 2
    default property alias content: contentSlot.data

    // Animate the silhouette inside a stable texture. The content stays outside
    // the shadow layer so updates to video, text and graphs never redraw it.
    Item {
        width: Math.ceil(Math.max(root.width, root.shadowWidth))
        height: Math.ceil(Math.max(root.height, root.shadowHeight))
        layer.enabled: root.visible && root.enableShadow && CompositorService.shadowsActive

        Rectangle {
            width: root.width
            height: root.height
            radius: root.radius
            color: Theme.bg
            antialiasing: true

            Behavior on color {
                ColorAnimation {
                    duration: Constants.animNormal
                }

            }

        }

        layer.effect: ConvexShadow {
        }

    }

    Item {
        id: contentSlot

        anchors.fill: parent
    }

}
