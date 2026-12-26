import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Core.Windows
import qs.Modules.Bar.Widgets.SystemTray
import qs.Modules.ControlCenter
import qs.Modules.NotificationCenter

Item {
    id: root

    readonly property alias blurItem: sidebarWindow.blurItem
    property var notificationService: null
    readonly property bool isControlCenter: AppState.isWidgetOpen("controlCenter")
    readonly property bool isNotificationsCenter: AppState.isWidgetOpen("notificationsCenter")
    readonly property bool isTray: activeWidgetId.startsWith("systemTray_")
    readonly property var activeTrayItem: {
        if (!isTray)
            return null;

        if (AppState.activeTrayItemPinned || activeWidgetId === AppState.activeWidget)
            return AppState.resolvedTrayItem;

        return AppState.trayItemAt(AppState.trayIndexFor(activeWidgetId));
    }
    readonly property string activeWidgetId: {
        if (!root.enabled)
            return "";

        if (AppState.activeWidget === "controlCenter")
            return "controlCenter";

        if (AppState.activeWidget === "notificationsCenter")
            return "notificationsCenter";

        if (AppState.activeWidget && AppState.activeWidget.startsWith("systemTray_"))
            return AppState.activeWidget;

        if (isControlCenter)
            return "controlCenter";

        if (isNotificationsCenter)
            return "notificationsCenter";

        for (let i = 0; i < AppState.activeWidgetsList.length; i++) {
            let item = AppState.activeWidgetsList[i];
            if (item && item.startsWith("systemTray_"))
                return item;

        }
        return "";
    }
    readonly property bool isOpen: activeWidgetId !== ""
    property string displayedWidgetId: ""
    readonly property bool _visible: sidebarWindow._visible
    property alias controlCenterWidget: ccFacade
    property alias notificationsCenterWidget: ncFacade
    readonly property var activeTrayMenu: isTray ? sidebarWindow : null
    property real contentCrossFade: 1

    onActiveWidgetIdChanged: {
        if (activeWidgetId !== "") {
            if (isOpen && displayedWidgetId !== "" && displayedWidgetId !== activeWidgetId) {
                contentCrossFade = 0;
                displayedWidgetId = activeWidgetId;
                contentFadeTimer.restart();
            } else {
                displayedWidgetId = activeWidgetId;
                contentCrossFade = 1;
            }
        }
    }
    anchors.fill: parent

    // Resilient facades with Connections so external JS reads to .isOpen remain reactive
    QtObject {
        id: ccFacade

        property bool isOpen: AppState.isWidgetOpen("controlCenter")
    }

    QtObject {
        id: ncFacade

        property bool isOpen: AppState.isWidgetOpen("notificationsCenter")
    }

    Connections {
        function onActiveWidgetChanged() {
            ccFacade.isOpen = AppState.isWidgetOpen("controlCenter");
            ncFacade.isOpen = AppState.isWidgetOpen("notificationsCenter");
        }

        function onActiveWidgetsListChanged() {
            ccFacade.isOpen = AppState.isWidgetOpen("controlCenter");
            ncFacade.isOpen = AppState.isWidgetOpen("notificationsCenter");
        }

        function onToggleWidget() {
            Qt.callLater(() => {
                ccFacade.isOpen = AppState.isWidgetOpen("controlCenter");
                ncFacade.isOpen = AppState.isWidgetOpen("notificationsCenter");
            });
        }

        function onOpenWidget() {
            Qt.callLater(() => {
                ccFacade.isOpen = AppState.isWidgetOpen("controlCenter");
                ncFacade.isOpen = AppState.isWidgetOpen("notificationsCenter");
            });
        }

        target: AppState
    }

    Timer {
        id: contentFadeTimer

        interval: 40
        repeat: false
        onTriggered: {
            root.contentCrossFade = 1;
        }
    }

    Binding {
        target: sidebarWindow
        property: "isOpen"
        value: root.isOpen
    }

    SidebarWindow {
        id: sidebarWindow

        anchors.fill: parent
        widgetId: root.activeWidgetId !== "" ? root.activeWidgetId : root.displayedWidgetId
        convexShadow: true
        positionAtLeft: false
        backgroundColor: Theme.bg
        alignTop: root.displayedWidgetId.startsWith("systemTray_")
        topOffset: SettingsService.barEdgeMode ? Constants.size4Xl + Constants.sizeXs : 80
        preferredWidth: 0
        preferredHeight: 0
        // Exact original dimensions per widget
        contentWidth: {
            if (root.displayedWidgetId === "controlCenter")
                return controls.item?.implicitWidth || Constants.controlCenterWidth;

            if (root.displayedWidgetId === "notificationsCenter")
                return notifications.item?.implicitWidth || 400;

            if (root.displayedWidgetId.startsWith("systemTray_"))
                return SettingsService.barEdgeMode
                    ? Math.max(Constants.appSidebarWidth, Math.min(Constants.edgeTrayMaxWidth, tray.item?.implicitWidth ?? 0))
                    : 300;

            return 500;
        }
        contentHeight: {
            if (root.displayedWidgetId === "controlCenter")
                return controls.item?.implicitHeight || 600;

            if (root.displayedWidgetId === "notificationsCenter")
                return Constants.notificationCenterHeight;

            if (root.displayedWidgetId.startsWith("systemTray_"))
                return SettingsService.barEdgeMode
                    ? Math.max(Constants.edgeTrayMinHeight, Math.min(Constants.edgeTrayMaxHeight, tray.item?.implicitHeight ?? 0))
                    : 340;

            return 600;
        }
        onFullyClosed: {
            if (!root.isOpen)
                root.displayedWidgetId = "";
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            opacity: root.contentCrossFade
            currentIndex: root.displayedWidgetId.startsWith("systemTray_") ? 2
                : root.displayedWidgetId === "notificationsCenter" ? 1 : 0

            Loader {
                id: controls

                active: root.enabled
                asynchronous: !root.isControlCenter
                focus: visible
                sourceComponent: ControlCenterContent {
                    widget: sidebarWindow
                    notificationService: root.notificationService
                }
            }

            Loader {
                id: notifications

                active: root.enabled
                asynchronous: !root.isNotificationsCenter
                focus: visible
                sourceComponent: NotificationCenter {
                    controlCenterOpen: root.isNotificationsCenter
                    notificationService: root.notificationService
                }
            }

            Loader {
                id: tray
                active: root.displayedWidgetId.startsWith("systemTray_")
                focus: visible
                sourceComponent: TrayMenu {
                    menuHandle: root.activeTrayItem?.menu ?? null
                    title: AppState.trayTitle(root.activeTrayItem)
                    onBackRequested: sidebarWindow.close()
                    onCloseRequested: sidebarWindow.close()
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Constants.animFast
                    easing.type: Easing.OutCubic
                }

            }

        }

    }
}
