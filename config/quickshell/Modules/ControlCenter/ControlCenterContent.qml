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

    function openSettings(tab) {
        AppState.pendingSettingsTab = tab;
        AppState.closeWidget("controlCenter");
        AppState.openWidget("minflair_settings");
    }

    spacing: Constants.sizeLg
    implicitWidth: Math.max(Constants.controlCenterWidth, quickSettings.implicitWidth)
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

        RowLayout {
            visible: SystemInfoService.hasBattery
            spacing: Constants.size2Xs

            SvgIcon {
                flat: true
                icon: SystemInfoService.batteryStatus === "Charging" ? "charger-filled" : "charger"
                iconColor: Theme.accent
            }

            ThemedText {
                text: SystemInfoService.batteryPercentage
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
            }

        }

        SvgIconButton {
            id: audioSettings

            flat: true
            icon: "volume"
            iconSize: Constants.sizeXl
            padding: Constants.sizeXs
            onClicked: root.openSettings(9)

            ThemedTooltip {
                visible: audioSettings.hovered
                text: "Audio settings"
            }

        }

        SvgIconButton {
            id: generalSettings

            flat: true
            icon: "tune"
            iconSize: Constants.sizeXl
            padding: Constants.sizeXs
            onClicked: root.openSettings(0)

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
        quickSettingsOpen: root.isWidgetOpen
        notificationService: root.notificationService
    }

    PerformanceWidget {
        Layout.fillWidth: true
        visible: quickSettings.activePageIndex === 0
    }

}
