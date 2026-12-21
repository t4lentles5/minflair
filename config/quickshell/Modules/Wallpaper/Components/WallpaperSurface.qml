import QtQuick
import qs.Core
import qs.Core.Services

Rectangle {
    id: root

    required property string path
    required property bool suspended
    readonly property url fileUrl: "file://" + path.split("/").map(encodeURIComponent).join("/")
    readonly property bool video: /\.(mp4|webm)$/i.test(path)
    readonly property bool animated: /\.(gif|webp)$/i.test(path)
    readonly property bool ready: media.item?.ready ?? false
    readonly property bool failed: media.status === Loader.Error || !!media.item?.failed
    readonly property var crop: WallpaperManager.cropFor(path)
    readonly property string mode: WallpaperManager.resizeMode

    color: Theme.black
    clip: true

    Loader {
        id: media

        readonly property real ratio: item?.ratio || 1
        readonly property real fitWidth: Math.min(root.width, root.height * ratio)
        readonly property real cropWidth: Math.max(root.width, root.height * ratio) * root.crop.zoom

        width: root.mode === "stretch" ? root.width : root.mode === "fit" ? fitWidth : cropWidth
        height: root.mode === "stretch" ? root.height : width / ratio
        x: (root.width - width) * (root.mode === "crop" ? root.crop.x : 0.5)
        y: (root.height - height) * (root.mode === "crop" ? root.crop.y : 0.5)
        // Load Qt Multimedia only for video files. Image-only installations
        // can still start the shell without the multimedia plugin.
        Component.onCompleted: {
            if (root.video) {
                setSource("VideoWallpaper.qml", {
                    fileUrl: root.fileUrl,
                    suspended: Qt.binding(() => root.suspended)
                });
            } else {
                sourceComponent = root.animated ? animationComponent : stillComponent;
            }
        }
    }

    Component {
        id: stillComponent

        Image {
            readonly property bool ready: status === Image.Ready
            readonly property bool failed: status === Image.Error
            readonly property real ratio: implicitWidth / Math.max(1, implicitHeight)

            source: root.fileUrl
            fillMode: Image.Stretch
            asynchronous: true
            autoTransform: true
            cache: false
        }
    }

    Component {
        id: animationComponent

        AnimatedImage {
            readonly property bool ready: status === Image.Ready
            readonly property bool failed: status === Image.Error
            readonly property real ratio: implicitWidth / Math.max(1, implicitHeight)

            source: root.fileUrl
            fillMode: Image.Stretch
            asynchronous: true
            // Caching every decoded frame of a 4K animation can exhaust memory.
            cache: false
            paused: root.suspended
        }
    }
}
