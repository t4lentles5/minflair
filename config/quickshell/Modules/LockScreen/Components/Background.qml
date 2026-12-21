import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Core.Components

Rectangle {
    id: root

    required property bool active
    required property real entryProgress
    required property real exitProgress
    readonly property Item wallpaperHost: handedBack ? null : host
    property bool handedBack: false
    readonly property bool holdingFrame: exitProgress >= 0.5 && (handedBack || host.children.length > 0)
    readonly property bool loading: still.item?.status === Image.Loading
    property real focusProgress: active ? 1 : 0

    // Return the live renderer only after the lock window has captured its own frame.
    Connections {
        target: root.Window.window
        enabled: root.holdingFrame && !root.handedBack
        function onFrameSwapped() {
            root.handedBack = true;
        }
    }

    Behavior on focusProgress {
        NumberAnimation { duration: Constants.animSlow; easing.type: Easing.OutCubic }
    }
    color: Theme.opaqueBg
    clip: true

    Item {
        id: wallpaper
        anchors.fill: parent
        Item {
            id: host
            anchors.fill: parent
            layer.enabled: root.holdingFrame
            layer.live: false
        }

        Loader {
            id: still
            anchors.fill: parent
            active: !root.handedBack && host.children.length === 0
            sourceComponent: WallpaperStill {
                resolution: Math.ceil(width)
            }
        }

        readonly property real depth: (1 - root.entryProgress * (1 - root.focusProgress)) * (1 - root.exitProgress)
        scale: 1 + (Constants.profileBannerHoverScale - 1) * depth
        layer.enabled: depth > 0
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: Constants.size2Xl
            blur: wallpaper.depth
        }
    }

    Rectangle {
        anchors.fill: parent
        opacity: 1 - root.exitProgress
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Theme.opaqueBg, Constants.lockEdgeOpacity) }
            GradientStop { position: 0.5; color: Qt.alpha(Theme.opaqueBg, Constants.lockCenterOpacity) }
            GradientStop { position: 1; color: Qt.alpha(Theme.opaqueBg, Constants.lockEdgeOpacity) }
        }
    }
}
