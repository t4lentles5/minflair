import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Core
import qs.Core.Services
import qs.Core.Components
import qs.Modules.Bar.Components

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
        active: SettingsService.desktopWidgetsEnabled
            && (SettingsService.desktopClockEnabled || SettingsService.desktopMusicEnabled || SettingsService.desktopSystemEnabled || SettingsService.desktopCavaEnabled)
            && !root.lockHost && !DisplayProfileService.gameModeActive

        DesktopWidgetWindow {
            id: desktopWindow

            screen: root.screen
            WlrLayershell.layer: WlrLayer.Bottom
            focusable: music.pickerOpen
            mask: Region {
                item: music.pickerOpen ? desktopWindow.contentItem : music.visible ? music : null
                radius: music.pickerOpen ? 0 : music.radius
            }
            clockItem: clock
            musicItem: music
            systemItem: systemMonitor

            PanelFocusGrab {
                panel: desktopWindow
                needsFocus: music.pickerOpen
                onCleared: music.closePicker()
            }

            DesktopCava {
                visible: SettingsService.desktopCavaEnabled
                output: root.screen?.name ?? ""
            }

            DesktopMusic {
                id: music
                visible: SettingsService.desktopMusicEnabled
                output: root.screen?.name ?? ""
            }

            DesktopSystem {
                id: systemMonitor
                visible: SettingsService.desktopSystemEnabled
                output: root.screen?.name ?? ""
            }

            DesktopClock {
                id: clock
                visible: SettingsService.desktopClockEnabled
                output: root.screen?.name ?? ""
            }
        }
    }
}
