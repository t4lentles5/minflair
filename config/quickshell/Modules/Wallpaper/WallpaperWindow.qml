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
    readonly property string outputName: screen?.name ?? ""
    readonly property bool widgetsEnabled: SettingsService.desktopWidgetsEnabled && !lockHost && !DisplayProfileService.gameModeActive
    readonly property DesktopTasks tasksWidget: tasksLoader.item?.widget ?? null
    readonly property DesktopMusic musicWidget: musicLoader.item?.widget ?? null
    readonly property var monitor: CompositorService.isHyprland ? Hyprland.monitorFor(screen) : null
    readonly property bool poweredOff: monitor?.lastIpcObject?.dpmsStatus === false
    readonly property var activeWindow: ToplevelManager.activeToplevel
    readonly property bool fullscreen: monitor ? !!monitor.activeWorkspace?.hasFullscreen
        : !!activeWindow?.fullscreen && activeWindow.screens.includes(screen)

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "minflair-wallpaper"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    focusable: !!musicWidget?.pickerOpen || !!tasksWidget?.editing
    color: Qt.alpha(Theme.bg, 0)
    mask: Region {
        Region {
            item: root.tasksWidget
            radius: root.tasksWidget?.radius ?? 0
        }
        item: root.musicWidget?.pickerOpen ? root.contentItem : root.musicWidget?.visible ? root.musicWidget : null
        radius: root.musicWidget?.pickerOpen ? 0 : (root.musicWidget?.radius ?? 0)
    }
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

    // Composite widgets with the wallpaper so both share the same workspace effects.
    // A full-size host lets each widget calculate its own size and position.
    Loader {
        anchors.fill: parent
        active: root.widgetsEnabled && SettingsService.desktopCavaEnabled
        sourceComponent: Item {
            DesktopCava {
                output: root.outputName
            }
        }
    }

    PanelFocusGrab {
        panel: root
        needsFocus: root.focusable
        onCleared: {
            root.tasksWidget?.finish();
            root.musicWidget?.closePicker();
        }
    }

    Loader {
        id: tasksLoader
        anchors.fill: parent
        active: root.widgetsEnabled && SettingsService.desktopTasksEnabled
        sourceComponent: Item {
            readonly property alias widget: tasks

            DesktopTasks {
                id: tasks
                output: root.outputName
            }
        }
    }

    Loader {
        id: musicLoader
        anchors.fill: parent
        active: root.widgetsEnabled && SettingsService.desktopMusicEnabled
        sourceComponent: Item {
            readonly property alias widget: music

            DesktopMusic {
                id: music
                output: root.outputName
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.widgetsEnabled && SettingsService.desktopSystemEnabled
        sourceComponent: Item {
            DesktopSystem {
                output: root.outputName
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.widgetsEnabled && SettingsService.desktopGithubEnabled
        sourceComponent: Item {
            DesktopGithub {
                output: root.outputName
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.widgetsEnabled && SettingsService.desktopClockEnabled
        sourceComponent: Item {
            DesktopClock {
                output: root.outputName
            }
        }
    }
}
