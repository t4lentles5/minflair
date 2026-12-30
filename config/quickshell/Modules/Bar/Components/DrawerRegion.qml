import QtQuick
import Quickshell

// Match ConvexDrawerShape at either horizontal edge, including its animated height.
Region {
    id: root

    required property Item drawer
    required property bool shown
    required property int flare
    required property int arcHeight
    property bool bottom: false
    property int offsetX: 0
    property int offsetY: 0

    x: offsetX + (drawer?.x ?? 0) + flare
    y: offsetY + (drawer?.y ?? 0)
    width: shown ? Math.max(0, drawer.width - 2 * flare) : 0
    height: shown ? drawer.height : 0
    topLeftRadius: bottom ? arcHeight : 0
    topRightRadius: topLeftRadius
    bottomLeftRadius: bottom ? 0 : arcHeight
    bottomRightRadius: bottomLeftRadius

    FlareRegion {
        left: true
        bottom: root.bottom
        width: root.shown ? root.flare : 0
        height: root.arcHeight
        x: root.x - width
        y: bottom ? root.y + root.height - height : root.y
    }
    FlareRegion {
        left: false
        bottom: root.bottom
        width: root.shown ? root.flare : 0
        height: root.arcHeight
        x: root.x + root.width
        y: bottom ? root.y + root.height - height : root.y
    }
}
