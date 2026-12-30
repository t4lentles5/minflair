import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.ControlCenter.Widgets.PerformanceWidget
import qs.Modules.ControlCenter.Widgets.QuickSettings

ColumnLayout {
    id: root

    property var widget: null
    property var notificationService: null
    readonly property bool isWidgetOpen: widget ? (widget.isOpen !== undefined ? widget.isOpen : true) : true

    function resetViews() {
        if (quickSettings && typeof quickSettings.resetView === "function")
            quickSettings.resetView();

    }

    function openSettings() {
        AppState.pendingSettingsTab = AppState.profileSettingsTab;
        AppState.closeWidget("controlCenter");
        AppState.openWidget("minflair_settings");
    }

    spacing: Constants.panelCardSpacing
    implicitWidth: Math.max(PanelMetrics.controlCenterWidth, quickSettings.implicitWidth)
    Layout.fillWidth: true
    Layout.fillHeight: true

    Connections {
        function onFullyClosed() {
            root.resetViews();
        }

        target: root.widget
        ignoreUnknownSignals: true
    }

    RowLayout {
        Layout.fillWidth: true
        visible: quickSettings.activePageIndex === 0
        spacing: Constants.sizeXs

        ThemedText {
            Layout.fillWidth: true
            text: "Control Center"
            customSize: Constants.sizeLg
            font.bold: true
            elide: Text.ElideRight
        }

        SvgIconButton {
            id: generalSettings

            bgColor: Theme.bgSecondary
            hoverColor: Theme.accent
            icon: "settings"
            iconSize: Constants.sizeLg
            padding: Constants.sizeXs
            onClicked: root.openSettings()

            ThemedTooltip {
                visible: generalSettings.hovered
                text: "Settings"
            }

        }

    }

    QuickSettings {
        id: quickSettings

        Layout.fillWidth: true
        Layout.fillHeight: true
        quickSettingsOpen: root.visible && root.isWidgetOpen
        notificationService: root.notificationService
    }

    PerformanceWidget {
        Layout.fillWidth: true
        visible: quickSettings.activePageIndex === 0
    }

}
