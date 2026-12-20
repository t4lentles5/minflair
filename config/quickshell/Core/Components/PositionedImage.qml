import QtQuick

Item {
    id: root

    required property url preferred
    property url fallback
    property var crop: ({
    })
    property real positionX: Math.max(0, Math.min(1, crop.x ?? 0.5))
    property real positionY: Math.max(0, Math.min(1, crop.y ?? 0.5))
    property real zoom: Math.max(1, Math.min(4, crop.zoom ?? 1))
    property alias status: picture.status
    property alias sourceSize: picture.sourceSize
    readonly property real ratio: picture.implicitWidth / Math.max(1, picture.implicitHeight) || 1
    readonly property real overflowX: Math.max(0, picture.width - width)
    readonly property real overflowY: Math.max(0, picture.height - height)

    clip: true

    FallbackImage {
        id: picture

        preferred: root.preferred
        fallback: root.fallback
        width: Math.max(root.width, root.height * root.ratio) * root.zoom
        height: width / root.ratio
        x: -root.overflowX * root.positionX
        y: -root.overflowY * root.positionY
        fillMode: Image.Stretch
        asynchronous: true
        autoTransform: true
        mipmap: true
        cache: false
    }

}
