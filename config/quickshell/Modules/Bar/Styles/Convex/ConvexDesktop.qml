import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar
import qs.Modules.Bar.Components
import qs.Modules.Bar.Styles.Edge

PanelWindow {
    id: root

    required property var notificationService
    property bool isShellReady: false
    property string activeBarStyle: "convex"
    // The cached settings are read asynchronously, so barStyle still holds its
    // "convex" default for the first frames. Require settingsLoaded so the
    // convex surface (content and mask) never flashes before the saved style
    // is known.
    readonly property bool desktopActive: SettingsService.settingsLoaded && SettingsService.usesBottomDrawer && !DisplayProfileService.gameModeActive
    readonly property bool isExiting: !desktopActive
    property int barHeight: BarStyleConfig.barHeight("convex")
    property real animatedBarHeight: barHeight
    readonly property int bezelSize: SettingsService.barEdgeMode ? 0 : Constants.sizeXs
    // Niri places true fullscreen above the top layer. Let it decide when
    // to cover the frame because windowed fullscreen shares the Wayland flag.
    property bool hasFullscreen: CompositorService.isHyprland
        && CompositorService.focusedWorkspaceHasFullscreen && HyprlandService.isTrueFullscreen
    property real fsTransitionProg: hasFullscreen ? 0 : 1
    readonly property bool needsFocus: root.desktopActive && (SettingsService.barEdgeMode
        ? AppState.isFocusWidget(convexPanels.drawerWidget)
        : AppState.isFocusWidgetOpen && convexPanels.hasAnyDrawerOpen)

    function triggerStyleSwitch() {
        root.activeBarStyle = SettingsService.barStyle;
    }

    WlrLayershell.layer: CompositorService.isNiri && needsFocus ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: {
        if (!needsFocus)
            return WlrKeyboardFocus.None;

        return CompositorService.isHyprland ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive;
    }
    color: "transparent"
    Component.onCompleted: {
        activeBarStyle = SettingsService.barStyle;
        Qt.callLater(() => {
            isShellReady = true;
        });
    }
    onVisibleChanged: {
        if (visible && SettingsService.barStyle === "convex") {
            shellFrameContainer.enableTransitionAnim = false;
            root.activeBarStyle = "convex";
            barContainer.switchOpacity = 1;
            barContainer.scale = 1;
            convexBarTranslate.y = 0;
        }
    }

    Connections {
        function onSettingsLoadedChanged() {
            if (SettingsService.settingsLoaded)
                root.activeBarStyle = SettingsService.barStyle;

        }

        function onBarStyleChanged() {
            if (SettingsService.settingsLoaded && (root.activeBarStyle === "edge" || SettingsService.barEdgeMode))
                AppState.closeAllWidgets();
            root.triggerStyleSwitch();
        }

        target: SettingsService
    }

    Process {
        id: slurpCheckProcess

        property string previousDrawer: ""
        command: ["sh", "-c", "pidof slurp"]
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                if (SettingsService.barEdgeMode) {
                    // Focus may already have moved to the capture toolbar or a new drawer.
                    if (root.needsFocus && previousDrawer === convexPanels.drawerWidget)
                        AppState.closeWidget(previousDrawer);
                } else if (AppState.activeWidget !== "") {
                    AppState.activeWidget = "";
                }

            }
        }
    }

    PanelFocusGrab {
        panel: root
        needsFocus: root.needsFocus
        onCleared: {
            if (!slurpCheckProcess.running) {
                slurpCheckProcess.previousDrawer = convexPanels.drawerWidget;
                slurpCheckProcess.running = true;
            }
        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    ConvexExclusions {
        hasFullscreen: root.hasFullscreen
        barHeight: root.barHeight
        bezelSize: Constants.sizeXs
        isExiting: root.isExiting
    }

    Item {
        id: unifiedShadowGroup

        anchors.fill: parent
        opacity: root.desktopActive ? 1 : 0
        visible: root.desktopActive || opacity > 0.001
        // Translucent backgrounds need one composite to avoid overlapping shadows.
        layer.enabled: visible && CompositorService.shadowsActive && Theme.bg.a < 1
            && (root.fsTransitionProg > 0 || shellFrameContainer.visible || convexPanels.hasAnyPanelOpen)

        ConvexPanels {
            id: convexPanels

            enabled: root.desktopActive
            z: 1
            anchors.fill: parent
            barHeight: root.barHeight
            bezelSize: root.bezelSize
            notificationService: root.notificationService
        }

        Loader {
            id: feedback
            anchors.fill: parent
            z: 5
            active: root.desktopActive && SettingsService.barEdgeMode
            sourceComponent: EdgeFeedback {
                notificationService: root.notificationService
            }
        }

        ConvexFrameBezel {
            id: shellFrameContainer

            z: 10
            hasFrame: !SettingsService.barEdgeMode
            isShellReady: root.isShellReady
            barHeight: Math.round(root.animatedBarHeight)
            activeBarStyle: root.activeBarStyle
            bezelSize: root.bezelSize
            fsTransitionProg: root.fsTransitionProg
        }

        Item {
            id: barContainer

            property QtObject activeItem: convexLoader.item
            property real switchOpacity: 1

            z: 20
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: SettingsService.barEdgeMode ? Math.round(parent.width * Constants.edgeBarWidthRatio) : parent.width
            height: (activeItem && (activeItem.centerHeight || 0) > root.barHeight) ? activeItem.centerHeight : root.barHeight
            transformOrigin: Item.Top
            opacity: root.fsTransitionProg * switchOpacity
            visible: opacity > 0.01
            transform: [
                Translate {
                    id: convexBarTranslate

                    y: 0
                }
            ]

            Loader {
                id: convexLoader

                anchors.fill: parent
                active: root.desktopActive || unifiedShadowGroup.opacity > 0.001
                visible: true
                source: SettingsService.barEdgeMode ? "../Edge/EdgeBar.qml" : "ConvexBar.qml"
                onLoaded: {
                    if (item) {
                        item.notificationService = root.notificationService;
                        item.mainPanelWidget = Qt.binding(() => {
                            return convexPanels.dashboardWidget;
                        });
                        item.controlCenterWidget = Qt.binding(() => {
                            return convexPanels.controlCenterWidget;
                        });
                        item.notificationsCenterWidget = Qt.binding(() => {
                            return convexPanels.notificationsCenterWidget;
                        });
                    }
                }
            }

        }

        Behavior on opacity {
            NumberAnimation {
                duration: Constants.animFast
                easing.type: Easing.OutCubic
            }

        }

        layer.effect: ConvexShadow {}

    }

    Behavior on fsTransitionProg {
        NumberAnimation {
            duration: Constants.animNormal
            easing.type: Easing.InOutCubic
        }

    }

    // Attaching BackgroundEffect, even with a null region, overrides
    // Hyprland's alpha-based layer rule. Only Niri needs explicit regions.
    Binding {
        target: CompositorService.isNiri ? root.BackgroundEffect : null
        property: "blurRegion"
        value: root.convexBlur
    }

    property Region convexBlur: Region {
        readonly property var barShape: barContainer.activeItem?.blurShape
        readonly property bool barVisible: root.desktopActive && !!barShape
            && Theme.bg.a > 0 && barContainer.opacity >= Constants.blurFadeThreshold

        EdgeBarRegion {
            bar: barContainer
            shown: root.desktopActive && SettingsService.barEdgeMode && barContainer.visible && Theme.bg.a > 0
        }

        // The frame is a rounded cutout. Subtract it before adding the panels.
        Region {
            id: frameBlur
            readonly property bool shown: root.desktopActive && Theme.bg.a > 0 && shellFrameContainer.opacity >= Constants.blurFadeThreshold
            readonly property real bezel: shellFrameContainer.bezelSize * shellFrameContainer.fsTransitionProg
            readonly property real offset: shellFrameContainer.expandOffset
            y: shellFrameContainer.y
            width: shown ? shellFrameContainer.width : 0
            height: shown ? shellFrameContainer.height : 0

            Region {
                intersection: Intersection.Subtract
                x: frameBlur.bezel - frameBlur.offset
                y: frameBlur.y - frameBlur.offset
                width: Math.max(0, frameBlur.width - 2 * x)
                height: Math.max(0, frameBlur.height - frameBlur.bezel + 2 * frameBlur.offset)
                radius: shellFrameContainer.innerRadius
            }
        }
        Region {
            width: convexBlur.barVisible ? root.width : 0
            height: convexBlur.barShape?.topBezel ?? 0
        }
        Region {
            width: convexBlur.barVisible ? Math.max(0, (convexBlur.barShape?.leftW ?? 0) - (convexBlur.barShape?.flareWidth ?? 0)) : 0
            height: convexBlur.barShape?.baseHeight ?? 0
            bottomRightRadius: convexBlur.barShape?.bottomRadius ?? 0
        }
        Region {
            width: convexBlur.barVisible ? Math.max(0, (convexBlur.barShape?.rightW ?? 0) - (convexBlur.barShape?.flareWidth ?? 0)) : 0
            x: root.width - width
            height: convexBlur.barShape?.baseHeight ?? 0
            bottomLeftRadius: convexBlur.barShape?.bottomRadius ?? 0
        }
        Region {
            readonly property real flare: convexBlur.barShape?.flareWidth ?? 0
            x: (convexBlur.barShape?.centerX ?? 0) + flare
            width: convexBlur.barVisible ? Math.max(0, (convexBlur.barShape?.centerW ?? 0) - 2 * flare) : 0
            height: convexBlur.barShape?.centerHeight ?? 0
            bottomLeftRadius: convexBlur.barShape?.centerBottomRadius ?? 0
            bottomRightRadius: bottomLeftRadius
        }
        SidebarBlurRegion {
            panel: convexPanels.leftBlurItem
        }
        SidebarBlurRegion {
            panel: convexPanels.rightBlurItem
        }
        SurfaceBlurRegion {
            surfaceItem: convexPanels.bottomBlurItem
            cornerRadius: surfaceItem?.cornerRadius ?? 0
        }
    }

    mask: Region {
        Region {
            item: feedback.item?.popup.visible ? feedback.item.popup : null
        }
        EdgeBarRegion {
            bar: barContainer
            shown: root.desktopActive && SettingsService.barEdgeMode && barContainer.visible
        }
        // Convex top border and bar
        Region {
            x: 0
            y: 0
            width: root.desktopActive && SettingsService.barConvexMode ? root.width : 0
            height: root.desktopActive ? (root.barHeight * root.fsTransitionProg) : 0
        }

        // Left border
        Region {
            x: 0
            y: root.barHeight * root.fsTransitionProg
            width: root.desktopActive ? (root.bezelSize * root.fsTransitionProg) : 0
            height: root.desktopActive ? root.height : 0
        }

        // Right border
        Region {
            x: root.width - (root.bezelSize * root.fsTransitionProg)
            y: root.barHeight * root.fsTransitionProg
            width: root.desktopActive ? (root.bezelSize * root.fsTransitionProg) : 0
            height: root.desktopActive ? root.height : 0
        }

        // Bottom border
        Region {
            x: root.bezelSize * root.fsTransitionProg
            y: root.height - (root.bezelSize * root.fsTransitionProg)
            width: root.desktopActive ? (root.width - (2 * root.bezelSize * root.fsTransitionProg)) : 0
            height: root.desktopActive ? (root.bezelSize * root.fsTransitionProg) : 0
        }

        // Active Panels Overlay (Full Screen for Clicks/Focus)
        Region {
            property bool isActive: root.desktopActive && (convexPanels.hasAnyPanelOpen || convexPanels.isConvexCenterOpen)

            x: 0
            y: 0
            width: isActive ? root.width : 0
            height: isActive ? root.height : 0
        }

        // Convex Center Notch Expanded Region
        Region {
            readonly property bool isConvexExpanded: root.activeBarStyle === "convex" && barContainer.activeItem && (barContainer.activeItem.centerHeight > root.barHeight)
            readonly property real cX: (root.activeBarStyle === "convex" && barContainer.activeItem) ? (barContainer.activeItem.centerX || 0) : 0
            readonly property real cW: (root.activeBarStyle === "convex" && barContainer.activeItem) ? (barContainer.activeItem.centerWidth || 0) : 0
            readonly property real cH: (root.activeBarStyle === "convex" && barContainer.activeItem) ? (barContainer.activeItem.centerHeight || 0) : 0

            x: isConvexExpanded ? (cX - 8) : 0
            y: 0
            width: isConvexExpanded ? (cW + 16) : 0
            height: isConvexExpanded ? (cH + 16) : 0
        }

    }

}
