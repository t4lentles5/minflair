import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Services

Rectangle {
    id: root

    required property string path
    required property bool suspended

    function localUrl(file) {
        return "file://" + file.split("/").map(encodeURIComponent).join("/");
    }

    readonly property url fileUrl: localUrl(path)
    readonly property bool optimized: !!movie.item?.ready && !movie.item.failed
    readonly property int pixelWidth: Math.round(width * Screen.devicePixelRatio)
    readonly property int pixelHeight: Math.round(height * Screen.devicePixelRatio)
    readonly property bool video: /\.(mp4|webm)$/i.test(path)
    readonly property bool animated: /\.(gif|webp)$/i.test(path)
    readonly property bool canOptimize: video || animated
    readonly property bool preparing: !!worker.item?.encoding && (!worker.item.finishedLookup
        || (!!worker.item.result && movie.status !== Loader.Error && !movie.item?.failed))
    readonly property bool ready: optimized || !!media.item?.ready
    readonly property bool failed: !preparing && !optimized && (media.status === Loader.Error || !!media.item?.failed)
    readonly property var crop: WallpaperManager.cropFor(path)
    readonly property string mode: WallpaperManager.resizeMode

    color: Theme.black
    clip: true

    // Recreate the worker when the physical output size changes.
    Loader {
        id: worker

        readonly property string resolution: root.pixelWidth + "x" + root.pixelHeight
        active: root.canOptimize && !DisplayProfileService.gameModeActive && root.pixelWidth > 0 && root.pixelHeight > 0
        onResolutionChanged: {
            if (item) {
                sourceComponent = null;
                sourceComponent = optimizer;
            }
        }
        sourceComponent: optimizer
    }

    Component {
        id: optimizer

        Process {
            id: job

            property bool encoding: false
            property string result: ""
            property bool finishedLookup: false

            command: ["python3", Quickshell.shellDir + "/Modules/Wallpaper/scripts/optimize_wallpaper.py",
                root.path, String(root.pixelWidth), String(root.pixelHeight)]
            stdout: StdioCollector { id: output }
            stderr: SplitParser {
                onRead: line => {
                    if (line.trim() === "encoding")
                        job.encoding = true;
                    else
                        console.warn("Wallpaper optimizer:", line);
                }
            }
            running: true
            onExited: code => {
                if (code === 0)
                    result = output.text.trim();
                finishedLookup = true;
            }
        }
    }

    Loader {
        id: media

        // Wait for the cache lookup before opening a potentially large original.
        // On a first conversion show the first frame until the movie is ready.
        active: !worker.active || (root.preparing && !root.optimized) || (!!worker.item?.finishedLookup
            && (!worker.item.result || movie.status === Loader.Error || !!movie.item?.failed))
        readonly property real ratio: root.optimized ? movie.item.ratio : item?.ratio || 1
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
                setSource(Qt.resolvedUrl("../../../Core/Components/LoopingVideo.qml"), {
                    fileUrl: root.fileUrl,
                    suspended: Qt.binding(() => root.suspended || root.preparing)
                });
            } else {
                sourceComponent = root.animated ? animationComponent : stillComponent;
            }
        }
    }

    Loader {
        id: movie

        readonly property string cachedPath: worker.item?.result ?? ""
        x: media.x
        y: media.y
        width: media.width
        height: media.height
        visible: root.optimized
        onCachedPathChanged: {
            if (cachedPath)
                setSource(Qt.resolvedUrl("../../../Core/Components/LoopingVideo.qml"), {
                    fileUrl: root.localUrl(cachedPath),
                    suspended: Qt.binding(() => root.suspended)
                });
            else
                source = "";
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
            paused: root.suspended || root.preparing
        }
    }
}
