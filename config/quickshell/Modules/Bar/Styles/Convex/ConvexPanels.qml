import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar.Styles.Convex
import qs.Modules.Dashboard
import qs.Core.Windows
import qs.Modules.Calendar

Item {
    id: root

    readonly property Item leftBlurItem: calendar.item?._visible ? calendar.item.blurItem : sidebarDashboard.blurItem
    readonly property alias rightBlurItem: rightHost.blurItem
    readonly property alias bottomBlurItem: bottomDrawer.blurItem
    required property int barHeight
    required property int bezelSize
    required property var notificationService
    property alias dashboardWidget: sidebarDashboard
    property alias controlCenterWidget: rightHost.controlCenterWidget
    property alias notificationsCenterWidget: rightHost.notificationsCenterWidget
    property alias activeTrayMenu: rightHost.activeTrayMenu
    readonly property bool hasAnySidebarOpen: !!calendar.item?._visible || (sidebarDashboard && (sidebarDashboard.isOpen || sidebarDashboard._visible)) || (rightHost && (rightHost.isOpen || rightHost._visible))
    readonly property string drawerWidget: bottomDrawer.activeWidgetId
    readonly property bool hasAnyDrawerOpen: bottomDrawer && (bottomDrawer.isOpen || bottomDrawer._visible)
    readonly property bool hasAnyPanelOpen: hasAnyDrawerOpen || hasAnySidebarOpen
    readonly property bool isConvexCenterOpen: root.enabled && SettingsService.barConvexMode && (AppState.isWidgetOpen("music") || AppState.isWidgetOpen("calendar"))

    anchors.fill: parent

    // Click outside to close any open panels/drawers
    MouseArea {
        anchors.fill: parent
        enabled: root.hasAnyPanelOpen || root.isConvexCenterOpen
        onClicked: {
            AppState.closeAllWidgets();
        }
    }

    // Left Sidebar: Dashboard
    Dashboard {
        id: sidebarDashboard

        anchors.fill: parent
        enabled: root.enabled
        isOpen: root.enabled && AppState.isWidgetOpen("dashboard")
    }

    Loader {
        id: calendar
        anchors.fill: parent
        active: root.enabled && SettingsService.barEdgeMode
        sourceComponent: SidebarWindow {
            id: calendarPanel
            widgetId: "calendar"
            isOpen: AppState.isWidgetOpen(widgetId)
            convexShadow: true
            positionAtLeft: true
            contentWidth: month.implicitWidth
            contentHeight: month.implicitHeight

            CalendarWidget {
                id: month
                widget: calendarPanel
            }
        }
    }

    // Unified Right Sidebar: Control Center, Notification Center & System Tray
    ConvexRightHost {
        id: rightHost

        anchors.fill: parent
        enabled: root.enabled
        notificationService: root.notificationService
    }

    // Unified Bottom Drawer: Launcher, Clipboard, Wallpaper, Power Menu & Screen Capture
    ConvexBottomHost {
        id: bottomDrawer

        enabled: root.enabled
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.bezelSize
    }

}
