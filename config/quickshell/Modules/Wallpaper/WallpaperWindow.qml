import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Core
import qs.Core.Services

PanelWindow {
    id: root

    required property bool sessionLocked
    readonly property var monitor: CompositorService.isHyprland ? Hyprland.monitorFor(screen) : null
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

    WallpaperRenderer {
        anchors.fill: parent
        suspended: root.sessionLocked || root.fullscreen || DisplayProfileService.gameModeActive
            || SystemInfoService.powerProfile === "power-saver"
    }
}
