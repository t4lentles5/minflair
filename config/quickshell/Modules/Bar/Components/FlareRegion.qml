import Quickshell

// The concave join is the area outside a quarter ellipse.
Region {
    id: root

    required property bool left
    property bool bottom: false

    Region {
        intersection: Intersection.Subtract
        shape: RegionShape.Ellipse
        x: root.left ? root.x - root.width : root.x
        y: root.bottom ? root.y - root.height : root.y
        width: 2 * root.width
        height: 2 * root.height
    }

}
