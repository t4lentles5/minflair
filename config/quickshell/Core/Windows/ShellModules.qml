import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Clipboard
import qs.Modules.KeybindsCheatSheet
import qs.Modules.Launcher
import qs.Modules.LockScreen
import qs.Modules.PackageManager
import qs.Modules.PackageManager.Components
import qs.Modules.Pomodoro
import qs.Modules.ScreenCapture
import qs.Modules.Settings
import qs.Modules.Wallpaper
import qs.Modules.WallpaperSelector

Item {
    id: root

    required property NotificationService notificationService

    LazyLoader {
        id: desktopEditorLoader

        property bool keepAlive: false

        active: AppState.editingDesktop || keepAlive

        DesktopEditor {
            Component.onCompleted: desktopEditorLoader.keepAlive = true
            onFullyClosed: desktopEditorLoader.keepAlive = false
        }

    }

    // Bar & media sockets
    WidgetLoader {
        widgetId: "dashboard"
    }

    WidgetLoader {
        widgetId: "controlCenter"
    }

    WidgetLoader {
        widgetId: "notificationsCenter"
    }

    WidgetLoader {
        widgetId: "music"
    }

    WidgetLoader {
        widgetId: "calendar"
    }

    // Application & drawer widgets
    WidgetLoader {
        widgetId: "launcher"

        sourceComponent: Component {
            Launcher {
            }

        }

    }

    WidgetLoader {
        widgetId: "clipboard"

        sourceComponent: Component {
            Clipboard {
            }

        }

    }

    WidgetLoader {
        widgetId: "wallpaper"

        sourceComponent: Component {
            WallpaperSelector {
            }

        }

    }

    WidgetLoader {
        widgetId: "screenshot"
        keepLoaded: item !== null && item.pendingPhoto

        sourceComponent: Component {
            OverlayWindow {
                id: captureWindow

                readonly property bool pendingPhoto: toolbar.pendingPhoto

                widgetId: "screenshot"
                positionAtBottom: true
                visible: _windowVisible && !toolbar.hidden
                onWidgetClosed: {
                    if (!pendingPhoto)
                        toolbar.cancel();

                }
                bottomOffset: SettingsService.barConvexMode && !DisplayProfileService.gameModeActive ? Constants.sizeLg : Constants.sizeXs
                contentPadding: 0
                windowRadius: toolbar.outerRadius
                popupBlurItem: toolbar.timerBackground
                enableShadow: true
                initialFocusItem: toolbar.initialFocusItem
                preferredWidth: toolbar.implicitWidth
                preferredHeight: toolbar.implicitHeight

                ScreenCaptureContent {
                    id: toolbar

                    widget: captureWindow
                    anchors.fill: parent
                }

            }

        }

    }

    WidgetLoader {
        widgetId: "powerMenu"
    }

    // Standalone application windows
    WidgetLoader {
        widgetId: "minflair_keybinds"
        exclusive: false

        sourceComponent: Component {
            KeybindsCheatSheet {
            }

        }

    }

    WidgetLoader {
        widgetId: "minflair_settings"
        exclusive: false

        sourceComponent: Component {
            Settings {
            }

        }

    }

    WidgetLoader {
        id: packageManagerLoader

        widgetId: "packagemanager"
        exclusive: false

        PackageInstallSession {
            id: packageInstallSession

            windowOpen: packageManagerLoader.item ? packageManagerLoader.item.isOpen : false
            onFinished: (outcome) => {
                const detail = outcome.status.replace(/\.$/, "") === outcome.title ? "" : outcome.status;
                root.notificationService.notify(outcome.title, detail, "box", "Package Manager", undefined, () => {
                    packageInstallSession.viewedResult = outcome;
                    packageInstallSession.showConsole = true;
                    AppState.openWidget("packagemanager");
                    if (packageManagerLoader.item)
                        packageManagerLoader.item.activateWindow();

                });
            }
        }

        sourceComponent: Component {
            PackageManager {
                installSession: packageInstallSession
            }

        }

    }

    WidgetLoader {
        widgetId: "pomodoro"
        exclusive: false

        sourceComponent: Component {
            Pomodoro {
            }

        }

    }

    Connections {
        function onWallpaperError(message) {
            root.notificationService.notify("Wallpaper", message, "picture");
        }

        target: WallpaperManager
    }

    // DPMS changes need not coincide with workspace or monitor changes.
    Timer {
        interval: 2000
        running: CompositorService.isHyprland && WallpaperManager.animated
        repeat: true
        triggeredOnStart: true
        onTriggered: Hyprland.refreshMonitors()
    }

    Variants {
        model: SettingsService.settingsLoaded ? Quickshell.screens : []

        delegate: WallpaperWindow {
            required property var modelData

            screen: modelData
            lockHost: WallpaperManager.animated ? lockScreen.wallpaperHostFor(modelData) : null
        }

    }

    LockScreen {
        id: lockScreen
    }

    DeploymentNotice {
        sessionLocked: lockScreen.sessionLocked
    }

}
