import QtQuick
import Quickshell
import qs.Core

// SidebarWindow fills the Convex surface. Follow the animated container's
// coordinates directly, including when only its position changes.
Region {
    id: root

    required property Item panel
    readonly property bool shown: !!panel?.visible && Theme.bg.a > 0
    readonly property bool left: panel?.positionAtLeft ?? false
    readonly property int bezel: panel?.bezel ?? 0
    readonly property int flareWidth: Math.round(panel?.flareX ?? 0)
    readonly property int flareHeight: Math.round(panel?.flareY ?? 0)
    readonly property int corner: Math.round(panel?.cornerRadius ?? 0)

    x: (panel?.x ?? 0) + (left ? bezel : 0)
    y: (panel?.y ?? 0) + flareHeight
    width: shown ? Math.max(0, panel.width - bezel) : 0
    height: shown ? Math.max(0, panel.height - 2 * flareHeight) : 0
    topLeftRadius: left ? 0 : corner
    bottomLeftRadius: topLeftRadius
    topRightRadius: left ? corner : 0
    bottomRightRadius: topRightRadius

    // Each concave join is the part of a rectangle outside a quarter ellipse.
    component Join: Region {
        id: joinRegion
        required property int edgeY
        x: root.left ? root.x : root.x + root.width - width
        width: Math.min(root.width, root.flareWidth)
        height: root.flareHeight

        Region {
            intersection: Intersection.Subtract
            shape: RegionShape.Ellipse
            x: root.left ? root.x : root.x + root.width - width
            y: joinRegion.edgeY - root.flareHeight
            width: 2 * root.flareWidth
            height: 2 * root.flareHeight
        }
    }

    Join {
        y: root.y - height
        edgeY: y
    }

    Join {
        y: root.y + root.height
        edgeY: y + height
    }
}
