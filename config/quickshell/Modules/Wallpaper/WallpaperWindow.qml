import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Core
import qs.Core.Services
import qs.Core.Components

PanelWindow {
    id: root

    required property Item lockHost
    readonly property var monitor: CompositorService.isHyprland ? Hyprland.monitorFor(screen) : null
    readonly property bool poweredOff: monitor?.lastIpcObject?.dpmsStatus === false
    readonly property var activeWindow: ToplevelManager.activeToplevel
    readonly property bool fullscreen: monitor ? !!monitor.activeWorkspace?.hasFullscreen
        : !!activeWindow?.fullscreen && activeWindow.screens.includes(screen)

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "minflair-wallpaper"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    focusable: false
    color: Qt.alpha(Theme.bg, 0)
    mask: Region {}
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Item {
        id: desktop
        anchors.fill: parent

        // A covered Wayland surface can be throttled until after the unlock.
        // Keep an opaque wallpaper underneath while the renderer is on the lock surface.
        Loader {
            anchors.fill: parent
            active: !!root.lockHost
            sourceComponent: WallpaperStill {
                resolution: Math.ceil(width)
            }
        }

        // Only the visual parent changes. Keep one decoder and playback position per output.
        WallpaperRenderer {
            parent: root.lockHost ?? desktop
            anchors.fill: parent
            suspended: root.poweredOff || root.fullscreen || DisplayProfileService.gameModeActive
                || SystemInfoService.powerProfile === "power-saver"
        }
    }

    // Compositor blur needs a separate surface above the wallpaper and below applications.
    LazyLoader {
        active: SettingsService.desktopClockEnabled && !root.lockHost && !DisplayProfileService.gameModeActive

        DesktopWidgetWindow {
            screen: root.screen
            WlrLayershell.layer: WlrLayer.Bottom
            focusable: false
            mask: Region {}
            clockItem: clock

            DesktopClock {
                id: clock
                output: root.screen?.name ?? ""
            }
        }
    }
}
