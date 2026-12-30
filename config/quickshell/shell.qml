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
    // Every enabled bar shares the minflair-bar layer rule, so the blur cache
    // may only stay on when all enabled bars can cache (disabled screens are
    // ignored).
    property var barCacheStateByScreen: ({
    })
    readonly property bool allEnabledBarsCanCacheBlur: {
        let hasEnabledBar = false;
        for (const screenName in barCacheStateByScreen) {
            const state = barCacheStateByScreen[screenName];
            if (!state || !state.enabled)
                continue;

            hasEnabledBar = true;
            if (!state.canCache)
                return false;

        }
        return hasEnabledBar;
    }

    function setBarCacheState(screenName, enabled, canCache) {
        const current = barCacheStateByScreen[screenName];
        if (current && current.enabled === enabled && current.canCache === canCache)
            return ;

        const next = Object.assign({
        }, barCacheStateByScreen);
        if (enabled === undefined)
            delete next[screenName];
        else
            next[screenName] = {
            "enabled": enabled,
            "canCache": canCache
        };
        barCacheStateByScreen = next;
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

        function editDesktop() {
            if (AppState.editingDesktop)
                AppState.editingDesktop = false;
            else
                AppState.editDesktop();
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
            // Compare screen names so a hotplug that reorders Quickshell.screens
            // does not depend on object identity.
            readonly property bool isPrimary: modelData && Quickshell.screens.length > 0 && modelData.name === Quickshell.screens[0].name
            readonly property bool barEnabled: barScreen.isPrimary || SettingsService.barShowSecondary
            readonly property bool canCacheBlur: convexDesktop.canCacheBlur || islandSurface.canCacheBlur
            readonly property bool panelsEnabled: barScreen.isPrimary

            function syncBarCacheState() {
                root.setBarCacheState(barScreen.screenName, barScreen.barEnabled, barScreen.canCacheBlur);
            }

            Component.onCompleted: syncBarCacheState()
            Component.onDestruction: root.setBarCacheState(barScreen.screenName, undefined)
            onBarEnabledChanged: syncBarCacheState()
            onCanCacheBlurChanged: syncBarCacheState()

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
                panelsEnabled: barScreen.panelsEnabled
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
                panelsEnabled: barScreen.panelsEnabled
            }

            GamingOverlay {
                notificationService: globalNotificationService
                screen: barScreen.modelData
                panelsEnabled: barScreen.panelsEnabled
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
        // Translucent bars need the same live backdrop as their expanded panels.
        value: Theme.bg.a === 1 && HyprlandService.shellBlurActive && HyprlandService.blurProfile === "quality" && root.allEnabledBarsCanCacheBlur
    }

    ShellModules {
        id: shellModules

        notificationService: globalNotificationService
    }

}
