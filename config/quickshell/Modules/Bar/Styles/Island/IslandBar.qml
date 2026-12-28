import QtQuick
import Quickshell
import qs.Core
import qs.Core.Services
import qs.Modules.Bar

Item {
    id: islandBar

    readonly property alias leftBlurItem: leftPill
    readonly property alias centerBlurItem: centerPill
    readonly property alias rightBlurItem: rightPill
    required property var notificationService
    property var mainPanelWidget: null
    // Secondary-screen bars render only the bar itself: no hosted panel/open
    // state, notification/OSD takeover, or global AppState writes.
    property bool panelsEnabled: true
    readonly property string currentPanel: AppState.activeWidget
    readonly property bool isHostPanel: islandBar.panelsEnabled && SettingsService.barIslandMode && (currentPanel === "dashboard" || currentPanel === "controlCenter" || currentPanel === "notificationsCenter" || currentPanel === "music" || currentPanel === "calendar" || currentPanel === "launcher" || currentPanel === "clipboard" || currentPanel === "wallpaper" || currentPanel === "powerMenu" || currentPanel.startsWith("systemTray_"))
    property string activePanelName: ""
    readonly property string effectivePanel: (islandBar.panelsEnabled && AppState.activeWidget !== "" && islandBar.isHostPanel) ? AppState.activeWidget : activePanelName
    property bool isOpen: false
    readonly property Item activePill: activeIslandTarget === "left" ? leftPill : activeIslandTarget === "right" ? rightPill : centerPill
    readonly property real bounceProgress: activePill.openProgress
    property bool isRemoving: false
    readonly property bool showMediaOnRight: (SettingsService.islandRightMode === "music") || (SettingsService.islandRightMode === "auto" && MprisService.hasTrack)
    property string currentIslandTarget: ""
    readonly property string activeIslandTarget: (isOpen || isRemoving) && currentIslandTarget !== "" ? currentIslandTarget : getTargetPill(effectivePanel)
    readonly property bool isOverlayActive: isOpen || (leftPill.openProgress > 0.001) || (centerPill.openProgress > 0.001) || (rightPill.openProgress > 0.001) || isRemoving
    readonly property bool needsFocus: (effectivePanel === "launcher" || effectivePanel === "clipboard" || effectivePanel === "wallpaper" || effectivePanel === "powerMenu")
    readonly property bool hasActiveNotifications: centerPill.hasActiveNotifications
    readonly property real notifProgress: centerPill.notifProgress
    readonly property bool isOccupied: isOverlayActive || hasActiveNotifications
    readonly property Item activeItem: activePill.activeItem
    // Bar Style Interface
    readonly property real leftWidth: 0
    readonly property real rightWidth: 0
    readonly property bool singlePill: SettingsService.islandSinglePill
    readonly property real centerX: singlePill ? centerPill.x : (leftPill ? leftPill.x : 0)
    readonly property real centerWidth: singlePill ? centerPill.width : ((leftPill && rightPill) ? Math.max(0, (rightPill.x + rightPill.width) - leftPill.x) : width)
    readonly property bool isExpanded: false
    readonly property string activeBarStyle: "island"
    // Geometry exposed for popupSurface mask
    readonly property real blockX: x + activePill.x + (activePill.isTranslated ? (activePill === leftPill ? -4 : activePill === rightPill ? 4 : 0) : 0)
    readonly property real blockY: activePill.y + (activePill.isTranslated ? 4 : 0)
    readonly property real blockWidth: activePill.width
    readonly property real blockHeight: activePill.height
    readonly property real currentHeight: Math.max(leftPill.height + (leftPill.isTranslated ? 4 : 0), Math.max(centerPill.height + (centerPill.isTranslated ? 4 : 0), rightPill.height + (rightPill.isTranslated ? 4 : 0)))
    // Ignore the changing panel dimensions until the bar returns to idle.
    readonly property real idleWidth: isOccupied ? 0 : centerWidth
    readonly property int idleSpacing: 5
    readonly property int pillGap: 10
    readonly property int edgeMargin: 16
    // Shared idle geometry so every pill keeps the same height, radius and glyph scale.
    // 36px keeps the pills compact without shrinking the artwork.
    readonly property real idleHeight: Constants.islandBarHeight
    readonly property real idleRadius: idleHeight / 2
    readonly property real idleGlyph: Constants.sizeXl

    function getTargetPill(panel) {
        if (singlePill)
            return panel === "" ? "" : "center";

        if (panel.startsWith("systemTray_"))
            return "center";

        if (panel === "dashboard")
            return "left";

        if (islandBar.showMediaOnRight) {
            if (panel === "music")
                return "right";

            if (panel === "controlCenter")
                return "center";

        } else {
            if (panel === "controlCenter")
                return "right";

            if (panel === "music")
                return "center";

        }
        if (panel === "calendar" || panel === "launcher" || panel === "clipboard" || panel === "wallpaper" || panel === "notificationsCenter" || panel === "powerMenu")
            return "center";

        return "";
    }

    function syncDimensions() {
        if (!islandBar.panelsEnabled)
            return ;

        if (idleWidth > 0) {
            AppState.barIslandWidth = idleWidth;
            AppState.barIslandHeight = idleHeight;
        }
    }

    function requestFocus() {
        if (!needsFocus)
            return ;

        let it = activeItem;
        if (it) {
            if (it.resetLauncher)
                it.resetLauncher();
            else if (it.resetClipboard)
                it.resetClipboard();
            else if (it.resetWallpaperSelector)
                it.resetWallpaperSelector();
            else if (it.resetPowerMenu)
                it.resetPowerMenu();
            if (it.initialFocusItem) {
                if (it.initialFocusItem.textField)
                    it.initialFocusItem.textField.forceActiveFocus();
                else
                    it.initialFocusItem.forceActiveFocus();
            } else {
                it.forceActiveFocus();
            }
        }
    }

    function triggerFocus() {
        focusTimer.restart();
    }

    function updateContent(newPanel) {
        if (!islandBar.panelsEnabled)
            return ;

        if (!SettingsService.barIslandMode) {
            closeImmediately();
            return ;
        }
        let target = getTargetPill(newPanel);
        if (target === "") {
            if (isOpen || isRemoving)
                close();

            return ;
        }
        let comp = islandComponents.getComponent(newPanel);
        if (!comp)
            return ;

        currentIslandTarget = target;
        activePanelName = newPanel;
        isRemoving = false;
        AppState.islandClosing = false;
        isOpen = true;
        AppState.isIslandOpen = true;
        leftPill.openProgress = (target === "left") ? 1 : 0;
        centerPill.openProgress = (target === "center") ? 1 : 0;
        rightPill.openProgress = (target === "right") ? 1 : 0;
    }

    function close() {
        if (!isOpen && !isRemoving)
            return ;

        isRemoving = true;
        AppState.islandClosing = true;
        isOpen = false;
        leftPill.openProgress = 0;
        centerPill.openProgress = 0;
        rightPill.openProgress = 0;
        if (!CompositorService.shellAnimationsEnabled)
            finishClosing();

    }

    function checkFinishClosing() {
        if (isRemoving && leftPill.openProgress === 0 && centerPill.openProgress === 0 && rightPill.openProgress === 0)
            finishClosing();

    }

    function finishClosing() {
        if (isRemoving) {
            isRemoving = false;
            AppState.islandClosing = false;
            currentIslandTarget = "";
            activePanelName = "";
            AppState.isIslandOpen = false;
            if (islandBar.panelsEnabled && (AppState.activeWidget === effectivePanel || isHostPanel))
                AppState.activeWidget = "";

            if (islandBar.panelsEnabled && hasActiveNotifications && !centerPill.isRemovingNotif)
                centerPill.restartDisplayTimer();

        }
    }

    function closeImmediately() {
        const wasOpen = isRemoving || isOpen;
        isRemoving = false;
        isOpen = false;
        currentIslandTarget = "";
        leftPill.openProgress = 0;
        centerPill.openProgress = 0;
        rightPill.openProgress = 0;
        activePanelName = "";
        if (!islandBar.panelsEnabled && !wasOpen)
            return ;

        AppState.islandClosing = false;
        AppState.isIslandOpen = false;
        if (SettingsService.barIslandMode && (isHostPanel || wasOpen))
            AppState.activeWidget = "";

    }
    onPanelsEnabledChanged: {
        if (!panelsEnabled)
            closeImmediately();
    }

    Keys.forwardTo: {
        if (!needsFocus || !activeItem || !activeItem.initialFocusItem)
            return [];

        let it = activeItem.initialFocusItem;
        return it.textField ? [it.textField, it] : [it];
    }
    Keys.enabled: isOpen && needsFocus
    Keys.onEscapePressed: close()
    anchors.left: parent ? parent.left : undefined
    anchors.right: parent ? parent.right : undefined
    anchors.top: parent ? parent.top : undefined
    implicitHeight: currentHeight
    height: currentHeight
    onIdleWidthChanged: syncDimensions()
    onIdleHeightChanged: syncDimensions()
    Component.onCompleted: syncDimensions()
    onHasActiveNotificationsChanged: {
        if (islandBar.panelsEnabled && SettingsService.barIslandMode) {
            let active = hasActiveNotifications && !centerPill.isRemovingNotif;
            AppState.hasActiveNotification = active;
            AppState.activeNotificationWidth = active ? centerPill.notifW : 0;
            AppState.activeNotificationHeight = active ? centerPill.notifH : 0;
        }
    }

    Timer {
        id: focusTimer

        interval: 30
        repeat: false
        onTriggered: {
            islandBar.requestFocus();
            focusRetryTimer.restart();
        }
    }

    Timer {
        id: focusRetryTimer

        interval: 90
        repeat: false
        onTriggered: islandBar.requestFocus()
    }

    IslandComponents {
        id: islandComponents

        islandBar: islandBar
        notificationService: islandBar.notificationService
    }

    Connections {
        function onActiveWidgetChanged() {
            if (islandBar.panelsEnabled && SettingsService.barIslandMode)
                updateContent(AppState.activeWidget);

        }

        target: AppState
    }

    Connections {
        function onBarIslandModeChanged() {
            if (!islandBar.panelsEnabled)
                return ;

            if (!SettingsService.barIslandMode)
                closeImmediately();
            else
                updateContent(AppState.activeWidget);
        }

        function onIslandShowTrayChanged() {
            if (islandBar.panelsEnabled && !SettingsService.islandShowTray && AppState.activeWidget.startsWith("systemTray_"))
                AppState.closeWidget(AppState.activeWidget);

        }

        function onIslandSinglePillChanged() {
            if (islandBar.isOpen || islandBar.isRemoving)
                islandBar.closeImmediately();

            islandBar.syncDimensions();
        }

        target: SettingsService
    }

    // MAIN THREE-ISLAND CONTAINER
    Item {
        id: islandContainer

        anchors.left: parent ? parent.left : undefined
        anchors.right: parent ? parent.right : undefined
        anchors.top: parent ? parent.top : undefined
        height: islandBar.currentHeight

        IslandLeftPill {
            id: leftPill

            islandBar: islandBar
            islandComponents: islandComponents
            centerPill: centerPill
            visible: !islandBar.singlePill
        }

        IslandCenterPill {
            id: centerPill

            islandBar: islandBar
            islandComponents: islandComponents
            islandContainer: islandContainer
            notificationService: islandBar.notificationService
        }

        IslandRightPill {
            id: rightPill

            islandBar: islandBar
            islandComponents: islandComponents
            islandContainer: islandContainer
            centerPill: centerPill
            visible: !islandBar.singlePill
        }

    }

}
