import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core.Services

PositionedImage {
    id: root

    required property string kind
    readonly property string original: kind === "avatar" ? ProfileService.avatar : ProfileService.banner
    readonly property bool customMovie: /\.(gif|webm|mp4)#\d+$/i.test(original)
    readonly property string poster: original.replace(/\.(gif|webm|mp4)(?=#\d+$)/i, ".png")
    // Round up to stable resolution tiers during layout changes and zooming.
    function tier(size) {
        return 2 ** Math.ceil(Math.log2(Math.max(1, size * zoom * Screen.devicePixelRatio)));
    }

    readonly property int pixelWidth: tier(width)
    readonly property int pixelHeight: tier(height)
    readonly property string key: pixelWidth + "x" + pixelHeight
    readonly property var preview: ProfileService.previews[original]?.[key]
    readonly property bool resolved: preview !== undefined
    readonly property bool optimize: customMovie && keepPlaybackLoaded && !stillOnly && width > 0 && height > 0
    readonly property bool usePreview: optimize && resolved && !!preview && !rejected
    property bool rejected: false

    property bool preloadMedia: false
    keepPlaybackLoaded: onScreen || (preloadMedia && customMovie && !stillOnly)

    onPreviewChanged: rejected = false
    onFailedChanged: {
        if (failed && usePreview)
            rejected = true;
    }

    stillOnly: DisplayProfileService.gameModeActive || SystemInfoService.powerProfile === "power-saver"
    preferred: !customMovie ? original : !optimize || !resolved ? poster : usePreview ? preview : original
    posterSource: customMovie ? poster : ""
    sourceSize.width: Math.ceil(width * zoom)

    Loader {
        active: root.optimize && !root.resolved
        sourceComponent: Process {
            id: worker

            property string requestedSource
            property string request
            function start() {
                requestedSource = root.original;
                request = root.key;
                const path = decodeURIComponent(root.original.split("#")[0].slice("file://".length));
                command = ["python3", Quickshell.shellDir + "/Modules/Wallpaper/scripts/optimize_wallpaper.py",
                    path, String(root.pixelWidth), String(root.pixelHeight), "--profile"];
                running = true;
            }

            Component.onCompleted: start()
            stdout: StdioCollector { id: result }
            onExited: code => {
                if (!root.optimize || root.resolved)
                    return;
                if (requestedSource !== root.original || request !== root.key) {
                    start();
                    return;
                }
                ProfileService.rememberPreview(requestedSource, request, code === 0 ? result.text.trim() : "");
            }
        }
    }
}
