import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Core.Services
import "Components"

Item {
    id: root

    required property bool suspended
    property string path: WallpaperManager.displayPath
    property Item current
    property Item incoming
    property real phase: 0
    // Reflect the spring overshoot so a moving edge never exposes the desktop.
    readonly property real progress: 1 - Math.abs(1 - phase)
    readonly property bool transitioning: transition.running
    property string direction: "left"
    readonly property int dx: direction === "left" ? -1 : direction === "right" ? 1 : 0
    readonly property int dy: direction === "up" ? -1 : direction === "down" ? 1 : 0
    property string effect: ""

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

        phase = 0;
        incoming = surface.createObject(root, { path: path });
        check();
    }

    function choose(options, previous) {
        const candidates = options.filter(value => value !== previous);
        return candidates[Math.floor(Math.random() * candidates.length)];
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
        const effects = HyprlandService.wallpaperEffects.filter(name =>
            GraphicsInfo.api !== GraphicsInfo.Software || (name !== "circle" && name !== "diagonal"));
        effect = type === "random" ? choose(effects, effect) : effects.includes(type) ? type : "fade";
        const requested = HyprlandService.wpTransitionDirection;
        direction = effect === "slide up" ? "up" : requested === "random"
            ? choose(HyprlandService.wallpaperDirections, direction) : requested;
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
        property: "phase"
        from: 0
        to: 1
        duration: WallpaperManager.transitionDuration
        easing.overshoot: Constants.wallpaperSpringOvershoot
        easing.type: {
            switch (HyprlandService.wpTransitionEasing) {
            case "linear": return Easing.Linear;
            case "ease-in-out": return Easing.InOutCubic;
            case "spring": return Easing.OutBack;
            default: return Easing.OutCubic;
            }
        }
        onFinished: root.finish()
    }

    Component {
        id: surface

        Item {
            id: layerItem

            required property string path
            readonly property bool ready: wallpaper.ready
            readonly property bool failed: wallpaper.failed
            readonly property bool entering: root.incoming === layerItem
            readonly property string mode: root.transitioning ? root.effect : ""
            readonly property real remaining: 1 - root.progress
            readonly property bool cardForeground: !entering && mode === "cards"
            readonly property bool curtain: entering && mode === "curtain"
            readonly property bool wipe: entering && mode === "wipe"
            readonly property bool masked: entering && (mode === "circle" || mode === "diagonal")
            readonly property real travel: {
                // The outgoing layer covers the offset edge of the slower backdrop.
                if (mode === "parallax")
                    return entering ? -remaining * Constants.wallpaperParallaxFactor : root.progress;
                // The old image recedes first, then accelerates off the screen.
                if (cardForeground)
                    return root.progress * root.progress;
                // Limit the pan to the overscan so every edge stays covered.
                if (mode === "cards")
                    return -(scale - 1) / 2;
                if (entering)
                    return ["slide", "slide up", "push"].includes(mode) ? -remaining : 0;
                if (mode === "push")
                    return root.progress;
                return 0;
            }

            // Clip the reveal without resizing the decoder or restarting the optimizer.
            clip: curtain || wipe
            width: root.width * (clip && root.dx ? root.progress : 1)
            height: root.height * (clip && root.dy ? root.progress : 1)
            x: clip ? (root.width - width) * (curtain ? 0.5 : root.dx < 0 ? 1 : 0)
                    : root.width * root.dx * travel
            y: clip ? (root.height - height) * (curtain ? 0.5 : root.dy < 0 ? 1 : 0)
                    : root.height * root.dy * travel
            visible: !entering || root.transitioning
            z: !entering && (mode === "cards" || mode === "parallax" || mode === "zoom out") ? 1 : 0
            opacity: {
                if (!entering)
                    return mode === "zoom out" ? remaining : 1;
                return ["fade", "zoom", "slide", "slide up"].includes(mode) ? root.progress : 1;
            }
            scale: {
                if (cardForeground)
                    return 1 - (1 - Constants.wallpaperCardsExitScale) * root.progress;
                if (mode === "cards")
                    return 1 + (Constants.wallpaperCardsBackdropScale - 1) * remaining;
                if (entering && mode === "zoom")
                    return 1 + (Constants.controlHoverScale - 1) * remaining;
                if (!entering && mode === "zoom out")
                    return 1 - (1 - Constants.wallpaperZoomOutScale) * root.progress;
                return 1;
            }
            onReadyChanged: Qt.callLater(root.check)
            onFailedChanged: Qt.callLater(root.check)

            WallpaperSurface {
                id: wallpaper

                path: layerItem.path
                width: root.width
                height: root.height
                x: layerItem.clip ? -layerItem.x : 0
                y: layerItem.clip ? -layerItem.y : 0
                suspended: root.suspended || (!layerItem.entering && root.transitioning)
                layer.enabled: layerItem.masked
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: ShaderEffectSource {
                        visible: false
                        hideSource: true
                        sourceItem: Item {
                            width: root.width
                            height: root.height

                            Rectangle {
                                readonly property bool circle: layerItem.mode === "circle"
                                // A diamond centered on a corner sweeps a straight diagonal.
                                readonly property real extent: circle ? Math.hypot(root.width, root.height)
                                    : Math.SQRT2 * (root.width + root.height)
                                width: extent * root.progress
                                height: width
                                radius: circle ? width / 2 : 0
                                rotation: circle ? 0 : 45
                                x: (circle ? root.width / 2 : root.dx < 0 || root.dy > 0 ? root.width : 0) - width / 2
                                y: (circle ? root.height / 2 : root.dx < 0 || root.dy < 0 ? root.height : 0) - height / 2
                                color: Theme.white
                                antialiasing: true
                            }
                        }
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: layerItem.cardForeground
                color: Qt.alpha(Theme.black, Constants.wallpaperCardsDim)
                opacity: visible ? root.progress : 0
            }
        }
    }
}
