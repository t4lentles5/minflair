import QtQuick
import Quickshell
import qs.Core
import qs.Modules.Bar

// Follow the top drawer's rounded body and both concave joins.
Region {
    id: root

    required property Item bar
    required property bool shown
    readonly property int flare: BarStyleConfig.edgeBarRadius
    readonly property int arcHeight: Math.round(bar.activeItem?.ry ?? 0)

    y: bar.y
    x: bar.x + flare
    width: shown ? Math.max(0, bar.width - 2 * flare) : 0
    height: shown ? bar.height : 0
    bottomLeftRadius: arcHeight
    bottomRightRadius: arcHeight

    component Join: Region {
        id: join
        required property int tip
        y: root.y
        width: root.shown ? root.flare : 0
        height: root.arcHeight

        Region {
            intersection: Intersection.Subtract
            shape: RegionShape.Ellipse
            y: join.y
            x: join.tip - root.flare
            width: 2 * root.flare
            height: 2 * root.arcHeight
        }
    }

    Join {
        x: root.x - root.flare
        tip: x
    }
    Join {
        x: root.x + root.width
        tip: x + root.flare
    }
}
