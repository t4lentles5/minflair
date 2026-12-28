import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar
import qs.Modules.Bar.Components

PanelWindow {
    id: root

    required property var notificationService
    required property PanelWindow barSurface
    required property real slideProgress
    required property bool barEnabled
    // Panels/drawers and notifications are hosted by the primary screen only.
    property bool panelsEnabled: true
    readonly property string activeBarStyle: SettingsService.barStyle
    readonly property real currentBarMarginTop: barSurface.barMarginTop
    readonly property real currentBarMarginSide: barSurface.barMarginSide
    readonly property real currentBarHeight: barSurface.barHeight
    readonly property var styleData: BarStyleConfig.styleOf(activeBarStyle)
    // Game Mode is handled by its own surfaces. The window stays mapped and
    // deactivates its content through the mask instead of becoming invisible.
    readonly property bool isGameMode: DisplayProfileService.gameModeActive
    readonly property bool hasFrame: styleData.hasFrame
    readonly property bool hasExpandableHost: styleData.hasExpandableHost && !root.isGameMode
    readonly property bool usesFloatingPopups: styleData.usesFloatingPopups
    readonly property bool isPill: root.barEnabled && styleData.isPill && !root.isGameMode
    readonly property QtObject activeHost: (root.barEnabled && root.panelsEnabled && SettingsService.barIslandMode && !root.isGameMode) ? barStrip : null
    readonly property bool needsFocus: (activeHost && activeHost.isOpen && activeHost.needsFocus)

    readonly property bool canCacheBlur: isPill && !barStrip.isOccupied
        && barStrip.height <= currentBarHeight

    WlrLayershell.namespace: CompositorService.isHyprland ? "minflair-bar" : "quickshell"
    WlrLayershell.layer: CompositorService.isNiri && needsFocus ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: {
        if (!needsFocus)
            return WlrKeyboardFocus.None;

        return CompositorService.isHyprland ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive;
    }
    color: "transparent"
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Process {
        id: slurpCheckProcess

        command: ["sh", "-c", "pidof slurp"]
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                if (activeHost && activeHost.isOpen)
                    activeHost.close();

            }
        }
    }

    PanelFocusGrab {
        panel: root
        needsFocus: root.needsFocus
        onCleared: {
            slurpCheckProcess.running = true;
        }
    }

    Item {
        anchors.fill: parent

        MouseArea {
            id: dismissArea

            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            enabled: root.hasExpandableHost && root.activeHost && root.activeHost.isOpen
            onClicked: {
                if (root.activeHost && typeof root.activeHost.close === "function")
                    root.activeHost.close();

                AppState.closeAllWidgets();
            }
        }

        Bar {
            id: barStrip

            activeBarStyle: root.activeBarStyle
            styleEnabled: root.isPill
            visible: root.isPill
            panelsEnabled: root.panelsEnabled
            z: (root.activeHost === barStrip && root.activeHost.isOpen) ? 30 : (root.activeHost === barStrip ? 5 : 1)
            notificationService: root.notificationService
            mainPanelWidget: null
            x: root.isPill ? 0 : root.currentBarMarginSide
            y: root.currentBarMarginTop - (1 - root.slideProgress) * (root.currentBarMarginTop + height + Constants.sizeXs)
            width: root.isPill ? root.width : (root.width - root.currentBarMarginSide * 2)
            height: (SettingsService.barIslandMode && barStrip.currentHeight > 0) ? barStrip.currentHeight : root.currentBarHeight
            transformOrigin: Item.Top
        }

    }

    // An empty protocol region disables blur even on a mapped, transparent
    // layer. Keep Niri's region independent of Hyprland preferences.
    BackgroundEffect.blurRegion: CompositorService.isNiri
        || (HyprlandService.shellBlurActive && root.isPill) ? root.islandBlur : null

    property Region islandBlur: Region {
        SurfaceBlurRegion {
            surfaceItem: barStrip.currentStyleItem?.leftBlurItem ?? null
            cornerRadius: surfaceItem?.radius ?? 0
        }
        SurfaceBlurRegion {
            surfaceItem: barStrip.currentStyleItem?.centerBlurItem ?? null
            cornerRadius: surfaceItem?.radius ?? 0
        }
        SurfaceBlurRegion {
            surfaceItem: barStrip.currentStyleItem?.rightBlurItem ?? null
            cornerRadius: surfaceItem?.radius ?? 0
        }
    }

    mask: Region {
        // Center (Island)
        Region {
            x: root.isPill ? (barStrip.x + barStrip.centerX - 16) : 0
            y: Math.min(0, barStrip.y)
            width: root.isPill ? (barStrip.centerWidth + 32) : 0
            height: root.isPill ? (barStrip.height + 40) : 0
        }

        // Expandable Host Overlay
        Region {
            property bool isActive: root.hasExpandableHost && root.activeHost && root.activeHost.isOverlayActive

            x: isActive ? (root.activeHost.isOpen ? 0 : root.activeHost.blockX) : 0
            y: isActive ? (root.activeHost.isOpen ? 0 : root.activeHost.blockY) : 0
            width: isActive ? (root.activeHost.isOpen ? root.width : root.activeHost.blockWidth) : 0
            height: isActive ? (root.activeHost.isOpen ? root.height : root.activeHost.blockHeight) : 0
        }

    }

}
