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

    // The compositor needs the wallpaper on a separate surface behind the widgets.
    DesktopWidgetWindow {
        id: widgets
        screen: root.screen
        visible: root.visible && root.widgetsEnabled
        WlrLayershell.layer: WlrLayer.Bottom
        clockItem: clockLoader.item?.widget ?? null
        systemItem: systemLoader.item?.widget ?? null
        githubItem: githubLoader.item?.widget ?? null
        fetchItem: fetchLoader.item?.widget ?? null
        weatherItem: weatherLoader.item?.widget ?? null
        musicItem: root.musicWidget
        tasksItem: root.tasksWidget
        focusable: !!root.musicWidget?.pickerOpen || !!root.tasksWidget?.editing
        mask: Region {
            Region {
                item: root.tasksWidget
                radius: root.tasksWidget?.radius ?? 0
            }
            item: root.musicWidget?.pickerOpen ? widgets.contentItem : root.musicWidget?.visible ? root.musicWidget : null
            radius: root.musicWidget?.pickerOpen ? 0 : (root.musicWidget?.radius ?? 0)
        }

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
            panel: widgets
            needsFocus: widgets.focusable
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
            id: systemLoader
            anchors.fill: parent
            active: root.widgetsEnabled && SettingsService.desktopSystemEnabled
            sourceComponent: Item {
                readonly property alias widget: system

                DesktopSystem {
                    id: system
                    output: root.outputName
                }
            }
        }

        Loader {
            id: githubLoader
            anchors.fill: parent
            active: root.widgetsEnabled && SettingsService.desktopGithubEnabled
            sourceComponent: Item {
                readonly property alias widget: github

                DesktopGithub {
                    id: github
                    output: root.outputName
                }
            }
        }

        Loader {
            id: fetchLoader
            anchors.fill: parent
            active: root.widgetsEnabled && SettingsService.desktopFetchEnabled
            sourceComponent: Item {
                readonly property alias widget: fetch

                DesktopFetch {
                    id: fetch
                    output: root.outputName
                }
            }
        }

        Loader {
            id: weatherLoader
            anchors.fill: parent
            active: root.widgetsEnabled && SettingsService.desktopWeatherEnabled
            sourceComponent: Item {
                readonly property alias widget: weather

                DesktopWeather {
                    id: weather
                    output: root.outputName
                }
            }
        }

        Loader {
            id: clockLoader
            anchors.fill: parent
            active: root.widgetsEnabled && SettingsService.desktopClockEnabled
            sourceComponent: Item {
                readonly property alias widget: clock

                DesktopClock {
                    id: clock
                    output: root.outputName
                }
            }
        }
    }
}
