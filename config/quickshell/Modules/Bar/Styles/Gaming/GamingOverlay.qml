import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar.Widgets.SystemTray
import qs.Modules.Calendar
import qs.Modules.Clipboard
import qs.Modules.ControlCenter
import qs.Modules.Dashboard
import qs.Modules.Launcher
import qs.Modules.Music
import qs.Modules.NotificationCenter
import qs.Modules.PowerMenu
import qs.Modules.WallpaperSelector

PanelWindow {
    id: root

    required property var notificationService
    // Global widget overlays are hosted by the primary screen only; secondary
    // screens still get the gaming bar itself from gamingBarSurface.
    property bool panelsEnabled: true
    readonly property int barHeight: Constants.gamingBarHeight
    readonly property int widgetOffset: barHeight + 8
    readonly property int edgeSpacing: 8
    // The window stays mapped and only activates its content in Game Mode, so
    // entering/leaving the profile never destroys the layer surface.
    readonly property bool isActive: root.panelsEnabled && DisplayProfileService.gameModeActive
    readonly property bool isControlCenter: root.isActive && AppState.isWidgetOpen("controlCenter")
    readonly property bool isNotificationsCenter: root.isActive && AppState.isWidgetOpen("notificationsCenter")
    readonly property bool isDashboard: root.isActive && AppState.isWidgetOpen("dashboard")
    readonly property bool isMusic: root.isActive && AppState.isWidgetOpen("music")
    readonly property bool isCalendar: root.isActive && AppState.isWidgetOpen("calendar")
    readonly property bool isLauncher: root.isActive && AppState.isWidgetOpen("launcher")
    readonly property bool isClipboard: root.isActive && AppState.isWidgetOpen("clipboard")
    readonly property bool isWallpaper: root.isActive && AppState.isWidgetOpen("wallpaper")
    readonly property bool isPowerMenu: root.isActive && AppState.isWidgetOpen("powerMenu")
    readonly property bool isTray: root.isActive && (AppState.activeWidget || "").startsWith("systemTray_")
    readonly property bool hasAnyOpen: isControlCenter || isNotificationsCenter || isDashboard || isMusic || isCalendar || isLauncher || isClipboard || isWallpaper || isPowerMenu || isTray
    readonly property bool needsFocus: isLauncher || isClipboard || isWallpaper || isPowerMenu
    readonly property var activeTrayItem: isTray ? AppState.resolvedTrayItem : null
    property var _pendingFocusItem: null
    property int _focusAttempts: 0

    function resolveFocusTarget(item) {
        if (!item)
            return null;

        if (item.textField)
            return item.textField;

        return item;
    }

    function scheduleContentFocus(item) {
        let target = resolveFocusTarget(item);
        if (!target)
            return ;

        _pendingFocusItem = target;
        _focusAttempts = 0;
        focusTimer.restart();
    }

    WlrLayershell.layer: CompositorService.isNiri && needsFocus ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: needsFocus ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    visible: SettingsService.settingsLoaded
    onVisibleChanged: {
        if (visible && needsFocus && _pendingFocusItem) {
            _focusAttempts = 0;
            focusTimer.restart();
        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    QtObject {
        id: widgetProxy

        property bool isOpen: root.hasAnyOpen
        property int cornerRadius: 0
        property real openProgress: 1
        property real bounceProgress: 1

        function close() {
            AppState.closeAllWidgets();
        }

        onIsOpenChanged: {
            if (!isOpen && root.hasAnyOpen)
                AppState.closeAllWidgets();

        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.topMargin: root.barHeight
        enabled: root.hasAnyOpen
        focus: root.needsFocus
        Keys.onEscapePressed: {
            AppState.closeAllWidgets();
        }
        onClicked: {
            AppState.closeAllWidgets();
        }
    }

    // The layer-shell surface only gets keyboard focus once it is mapped and
    // focusable, so focus must be re-applied after the window becomes active
    // (same approach used by OverlayWindow's initialFocusTimer).
    Timer {
        id: focusTimer

        interval: 30
        repeat: true
        onTriggered: {
            if (!root.needsFocus || !root.visible || !root._pendingFocusItem) {
                stop();
                return ;
            }
            if (root._pendingFocusItem.activeFocus) {
                stop();
                return ;
            }
            root._pendingFocusItem.forceActiveFocus();
            root._focusAttempts++;
            if (root._focusAttempts >= 10)
                stop();

        }
    }

    Rectangle {
        id: ccContainer

        visible: root.isControlCenter
        enabled: visible
        anchors.top: parent.top
        anchors.topMargin: root.widgetOffset
        anchors.right: parent.right
        anchors.rightMargin: root.edgeSpacing
        width: Math.min((ccContent.item?.implicitWidth ?? 0) + 24, root.width - 24)
        height: Math.min((ccContent.item?.implicitHeight ?? 0) + 24, root.height - 48)
        color: Theme.bg
        radius: 0
        border.width: 1
        border.color: Theme.border

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Loader {
            id: ccContent

            anchors.fill: parent
            anchors.margins: Constants.sizeSm
            active: parent.visible
            focus: active
            sourceComponent: ControlCenterContent {
                notificationService: root.notificationService
                widget: widgetProxy
            }
        }

    }

    Rectangle {
        id: ncContainer

        visible: root.isNotificationsCenter
        enabled: visible
        anchors.top: parent.top
        anchors.topMargin: root.widgetOffset
        anchors.right: parent.right
        anchors.rightMargin: root.edgeSpacing
        width: Math.min((ncContent.item?.implicitWidth ?? 0) + 24, root.width - 24)
        height: Math.min((ncContent.item?.implicitHeight ?? 0) + 24, root.height - 48)
        color: Theme.bg
        radius: 0
        border.width: 1
        border.color: Theme.border

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Loader {
            id: ncContent

            anchors.fill: parent
            anchors.margins: Constants.sizeSm
            active: parent.visible
            focus: active
            sourceComponent: NotificationCenter {
                notificationService: root.notificationService
                controlCenterOpen: true
            }
        }

    }

    Rectangle {
        id: dashboardContainer

        visible: root.isDashboard
        enabled: visible
        anchors.top: parent.top
        anchors.topMargin: root.widgetOffset
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min((dashboardContent.item?.implicitWidth ?? 0) + 24, root.width - 24)
        height: Math.min((dashboardContent.item?.implicitHeight ?? 0) + 24, root.height - 48)
        color: Theme.bg
        radius: 0
        border.width: 1
        border.color: Theme.border

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Loader {
            id: dashboardContent

            anchors.fill: parent
            anchors.margins: Constants.sizeSm
            active: parent.visible
            focus: active
            sourceComponent: DashboardContent {
                widget: widgetProxy
            }
        }

    }

    Rectangle {
        id: musicContainer

        visible: root.isMusic
        enabled: visible
        anchors.top: parent.top
        anchors.topMargin: root.widgetOffset
        anchors.right: parent.right
        anchors.rightMargin: root.edgeSpacing
        width: Math.min((musicContent.item?.implicitWidth ?? 0) + 24, root.width - 24)
        height: Math.min((musicContent.item?.implicitHeight ?? 0) + 24, root.height - 48)
        color: Theme.bg
        radius: 0
        border.width: 1
        border.color: Theme.border

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Loader {
            id: musicContent

            anchors.fill: parent
            anchors.margins: Constants.sizeSm
            active: parent.visible
            focus: active
            sourceComponent: MiniMusicWidget {
                widget: widgetProxy
            }
        }

    }

    Rectangle {
        id: calendarContainer

        visible: root.isCalendar
        enabled: visible
        anchors.top: parent.top
        anchors.topMargin: root.widgetOffset
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min((calendarContent.item?.implicitWidth ?? 0) + 24, root.width - 24)
        height: Math.min((calendarContent.item?.implicitHeight ?? 0) + 24, root.height - 48)
        color: Theme.bg
        radius: 0
        border.width: 1
        border.color: Theme.border

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Loader {
            id: calendarContent

            anchors.fill: parent
            anchors.margins: Constants.sizeSm
            active: parent.visible
            focus: active
            sourceComponent: CalendarWidget {
                widget: widgetProxy
            }
        }

    }

    Rectangle {
        id: trayContainer

        visible: root.isTray
        enabled: visible
        anchors.top: parent.top
        anchors.topMargin: root.widgetOffset
        anchors.right: parent.right
        anchors.rightMargin: root.edgeSpacing
        width: Math.min(300, root.width - 24)
        height: Math.min(340, root.height - 48)
        color: Theme.bg
        radius: 0
        border.width: 1
        border.color: Theme.border

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Loader {
            id: trayContent

            anchors.fill: parent
            anchors.margins: Constants.sizeXs
            active: parent.visible
            focus: active
            sourceComponent: TrayMenu {
                menuHandle: (root.isTray && root.activeTrayItem) ? root.activeTrayItem.menu : null
                title: AppState.trayTitle(root.activeTrayItem)
                onBackRequested: {
                    if (AppState.activeWidget !== "")
                        AppState.closeWidget(AppState.activeWidget);

                }
                onCloseRequested: {
                    if (AppState.activeWidget !== "")
                        AppState.closeWidget(AppState.activeWidget);

                }
            }
        }

    }

    Rectangle {
        id: launcherContainer

        visible: root.isLauncher
        enabled: visible
        anchors.centerIn: parent
        width: Math.min((launcherContent.item?.implicitWidth ?? 0) + 32, root.width - 40)
        height: Math.min((launcherContent.item?.implicitHeight ?? 0) + 32, root.height - 40)
        color: Theme.bg
        radius: 0
        border.width: 1
        border.color: Theme.border

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Loader {
            id: launcherContent

            anchors.fill: parent
            anchors.margins: Constants.sizeLg
            active: parent.visible
            focus: active
            onLoaded: root.scheduleContentFocus(item.initialFocusItem)
            sourceComponent: LauncherContent {
                widget: widgetProxy
            }
        }

    }

    Rectangle {
        id: clipboardContainer

        visible: root.isClipboard
        enabled: visible
        anchors.centerIn: parent
        width: Math.min((clipboardContent.item?.implicitWidth ?? 0) + 32, root.width - 40)
        height: Math.min((clipboardContent.item?.implicitHeight ?? 0) + 32, root.height - 40)
        color: Theme.bg
        radius: 0
        border.width: 1
        border.color: Theme.border

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Loader {
            id: clipboardContent

            anchors.fill: parent
            anchors.margins: Constants.sizeLg
            active: parent.visible
            focus: active
            onLoaded: root.scheduleContentFocus(item.initialFocusItem)
            sourceComponent: ClipboardContent {
                widget: widgetProxy
            }
        }

    }

    Rectangle {
        id: wallpaperContainer

        visible: root.isWallpaper
        enabled: visible
        anchors.centerIn: parent
        width: Math.min((wallpaperContent.item?.implicitWidth ?? 0) + 32, root.width - 40)
        height: Math.min((wallpaperContent.item?.implicitHeight ?? 0) + 32, root.height - 40)
        color: Theme.bg
        radius: 0
        border.width: 1
        border.color: Theme.border

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Loader {
            id: wallpaperContent

            anchors.fill: parent
            anchors.margins: Constants.sizeLg
            active: parent.visible
            focus: active
            onLoaded: root.scheduleContentFocus(item.initialFocusItem)
            sourceComponent: WallpaperSelectorContent {
                widget: widgetProxy
            }
        }

    }

    Rectangle {
        id: powerMenuContainer

        visible: root.isPowerMenu
        enabled: visible
        anchors.centerIn: parent
        width: (powerMenuContent.item?.implicitWidth ?? 0)
        height: (powerMenuContent.item?.implicitHeight ?? 0)
        color: Theme.bg
        radius: 0
        border.width: 1
        border.color: Theme.border
        Keys.onEscapePressed: function(event) {
            AppState.closeAllWidgets();
            event.accepted = true;
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Loader {
            id: powerMenuContent

            anchors.centerIn: parent
            active: parent.visible
            focus: active
            onLoaded: root.scheduleContentFocus(item.initialFocusItem)
            sourceComponent: PowerMenuContent {
                widget: widgetProxy
            }
        }

    }

    mask: Region {
        Region {
            x: 0
            y: root.barHeight
            width: root.hasAnyOpen ? root.width : 0
            height: root.hasAnyOpen ? Math.max(0, root.height - root.barHeight) : 0
        }

    }

}
