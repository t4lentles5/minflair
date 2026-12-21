import QtQuick
import qs.Core
import qs.Core.Services
import "Components"

Item {
    id: root

    required property bool suspended
    property string path: WallpaperManager.displayPath
    property WallpaperSurface current
    property WallpaperSurface incoming
    property real progress: 0
    property string effect: "fade"

    clip: true

    function load() {
        if (!path || incoming?.path === path)
            return;
        transition.stop();
        if (incoming) {
            incoming.destroy();
            incoming = null;
        }
        if (current?.path === path) {
            WallpaperManager.presented(path);
            return;
        }

        progress = 0;
        incoming = surface.createObject(root, { path: path });
        check();
    }

    function check() {
        if (!incoming || incoming.path !== path || transition.running)
            return;
        if (incoming.failed) {
            incoming.destroy();
            incoming = null;
            WallpaperManager.failed(path);
            return;
        }
        if (!incoming.ready)
            return;

        WallpaperManager.presented(path);
        if (!current || suspended || !WallpaperManager.enableTransitions || !Constants.animNormal) {
            finish();
            return;
        }

        const type = WallpaperManager.transitionType;
        effect = type === "random" ? ["fade", "slide", "zoom"][Math.floor(Math.random() * 3)] : type;
        transition.start();
    }

    function finish() {
        if (current)
            current.destroy();
        current = incoming;
        incoming = null;
    }

    onPathChanged: Qt.callLater(load)
    Component.onCompleted: load()

    NumberAnimation {
        id: transition

        target: root
        property: "progress"
        from: 0
        to: 1
        duration: WallpaperManager.transitionDuration
        easing.type: Easing.OutCubic
        onFinished: root.finish()
    }

    Component {
        id: surface

        WallpaperSurface {
            id: layerItem

            readonly property bool entering: root.incoming === layerItem
            width: root.width
            height: root.height
            suspended: root.suspended || (!entering && root.transitioning)
            opacity: entering ? root.progress : 1
            x: entering && root.effect === "slide" ? width * (1 - root.progress) : 0
            scale: entering && root.effect === "zoom" ? 1 + (Constants.controlHoverScale - 1) * (1 - root.progress) : 1
            onReadyChanged: Qt.callLater(root.check)
            onFailedChanged: Qt.callLater(root.check)
        }
    }

    readonly property bool transitioning: transition.running
}
