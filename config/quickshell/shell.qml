import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.Core
import qs.Core.Services
import qs.Core.Windows
import qs.Modules.Bar
import qs.Modules.Bar.Styles.Convex
import qs.Modules.Bar.Styles.Gaming

ShellRoot {
    id: root

    readonly property bool isGaming: DisplayProfileService.gameModeActive
    readonly property bool isConvex: SettingsService.barStyle === "convex"
    // The primary (first) screen always has a bar. Other screens keep their
    // surfaces mapped but deactivated unless Secondary Screen Bar is enabled.
    property var barCacheBlurByScreen: ({})
    readonly property bool anyBarCanCacheBlur: {
        for (const screenName in barCacheBlurByScreen) {
            if (barCacheBlurByScreen[screenName] === true)
                return true;
        }
        return false;
    }

    function setBarCacheBlur(screenName, canCache) {
        if (barCacheBlurByScreen[screenName] === canCache)
            return ;

        const next = Object.assign({}, barCacheBlurByScreen);
        if (canCache === undefined)
            delete next[screenName];
        else
            next[screenName] = canCache;
        barCacheBlurByScreen = next;
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSource, Pipewire.defaultAudioSink]
    }

    IpcHandler {
        function toggle(widgetId: string) {
            AppState.toggleWidget(widgetId);
        }

        function open(widgetId: string) {
            AppState.openWidget(widgetId);
        }

        function close(widgetId: string) {
            AppState.closeWidget(widgetId);
        }

        target: "widgets"
    }

    IpcHandler {
        function togglePin() {
            CompositorService.togglePinnedWindow();
        }

        target: "niriWindows"
    }

    IpcHandler {
        function showVolume(volume: string, isMuted: string) {
            OsdService.displayVolume(volume, isMuted);
        }

        function showMic(volume: string, isMuted: string) {
            OsdService.displayMic(volume, isMuted);
        }

        function showBrightness(percent: string) {
            OsdService.displayBrightness(percent);
        }

        function showMessage(title: string, value: string, icon: string) {
            let isMuted = (value === "OFF" || value === "Disabled" || title.indexOf("Disconnected") !== -1);
            OsdService.displayMessage(title, value, icon, !isMuted);
        }

        target: "osd"
    }

    NotificationService {
        id: globalNotificationService
    }

    // One complete set of bar surfaces per monitor. Surfaces stay mapped and
    // deactivate themselves through masks/exclusion zones so toggling the
    // secondary bar or switching bar styles never tears down layer windows.
    Component {
        id: barScreenComp

        Item {
            id: barScreen

            required property var modelData
            readonly property string screenName: modelData && modelData.name ? modelData.name : ""
            readonly property bool isPrimary: modelData === Quickshell.screens[0]
            readonly property bool barEnabled: barScreen.isPrimary || SettingsService.barShowSecondary
            readonly property bool canCacheBlur: convexDesktop.canCacheBlur || islandSurface.canCacheBlur

            Component.onCompleted: root.setBarCacheBlur(barScreen.screenName, barScreen.canCacheBlur)
            Component.onDestruction: root.setBarCacheBlur(barScreen.screenName, undefined)
            onCanCacheBlurChanged: root.setBarCacheBlur(barScreen.screenName, barScreen.canCacheBlur)

            PanelWindow {
                id: barSurface

                readonly property bool barEnabled: barScreen.barEnabled
                readonly property int barHeight: BarStyleConfig.barHeight(SettingsService.barStyle)
                readonly property int barMarginTop: BarStyleConfig.barMarginTop(SettingsService.barStyle)
                readonly property int barMarginSide: BarStyleConfig.barMarginSide(SettingsService.barStyle)

                screen: barScreen.modelData
                WlrLayershell.layer: WlrLayer.Top
                // Game Mode has its own bar and exclusive zone. This metrics-only
                // surface must not reserve space on top of the gaming bar.
                WlrLayershell.exclusionMode: (!barSurface.barEnabled || root.isGaming) ? ExclusionMode.Ignore : ExclusionMode.Auto
                color: "transparent"
                focusable: false
                implicitHeight: (!SettingsService.settingsLoaded || !barSurface.barEnabled) ? 0 : (barMarginTop + barHeight)
                visible: SettingsService.settingsLoaded

                anchors {
                    top: true
                    left: true
                    right: true
                }

                mask: Region {
                }

            }

            PanelWindow {
                id: gamingBarSurface

                readonly property bool barEnabled: barScreen.barEnabled

                screen: barScreen.modelData
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.exclusiveZone: (gamingBarSurface.barEnabled && root.isGaming) ? Constants.gamingBarHeight : 0
                color: "transparent"
                focusable: false
                implicitHeight: Constants.gamingBarHeight
                visible: SettingsService.settingsLoaded

                anchors {
                    top: true
                    left: true
                    right: true
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.bg
                    visible: gamingBarSurface.barEnabled && root.isGaming
                    enabled: gamingBarSurface.barEnabled && root.isGaming

                    GamingBar {
                        anchors.fill: parent
                        notificationService: globalNotificationService
                    }

                }

                mask: Region {
                    Region {
                        x: 0
                        y: 0
                        width: (gamingBarSurface.barEnabled && root.isGaming) ? gamingBarSurface.width : 0
                        height: (gamingBarSurface.barEnabled && root.isGaming) ? Constants.gamingBarHeight : 0
                    }

                }

            }

            // Both bar windows stay mapped while the shell runs. WlrLayershell destroys
            // its backing window when it becomes invisible, and Quickshell/Qt can crash
            // while tearing that window down, so style switches must not hide them.
            // Each window deactivates itself through its mask/content instead.
            BarOverlayWindow {
                id: islandSurface

                notificationService: globalNotificationService
                barSurface: barSurface
                barEnabled: barScreen.barEnabled
                slideProgress: AppState.barSlideProgress
                visible: SettingsService.settingsLoaded
                screen: barScreen.modelData
            }

            ConvexDesktop {
                id: convexDesktop

                slideProgress: AppState.barSlideProgress
                notificationService: globalNotificationService
                visible: SettingsService.settingsLoaded
                screen: barScreen.modelData
                barEnabled: barScreen.barEnabled
                panelsEnabled: barScreen.isPrimary
            }

            GamingOverlay {
                notificationService: globalNotificationService
                screen: barScreen.modelData
                panelsEnabled: barScreen.isPrimary
            }

        }

    }

    Variants {
        model: SettingsService.settingsLoaded ? Quickshell.screens : []
        delegate: barScreenComp
    }

    // Both bar surfaces share one layer rule. Follow every panel's complete
    // lifetime, including its closing animation, without per-frame IPC.
    Binding {
        target: CompositorService.isHyprland ? CompositorService.backend : null
        property: "cacheBarBlur"
        value: HyprlandService.shellBlurActive && HyprlandService.blurProfile === "quality" && root.anyBarCanCacheBlur
    }

    ShellModules {
        id: shellModules

        notificationService: globalNotificationService
    }

}
