import QtQuick
import QtQuick.Controls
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

    spacing: Constants.sizeSm
    implicitWidth: Math.max(500, quickSettings.implicitWidth)
    Layout.fillWidth: true
    Layout.fillHeight: true

    Connections {
        function onFullyClosed() {
            root.resetViews();
        }

        target: root.widget
        ignoreUnknownSignals: true
    }

    QuickSettings {
        id: quickSettings

        Layout.fillWidth: true
        Layout.fillHeight: true
        quickSettingsOpen: root.isWidgetOpen
        notificationService: root.notificationService
    }

    RowLayout {
        Layout.fillWidth: true
        visible: quickSettings.activePageIndex === 0
        spacing: Constants.sizeSm

        PerformanceWidget {
            id: performanceWidget

            Layout.fillWidth: true
        }

        SvgIconButton {
            id: audioSettings

            Layout.preferredWidth: performanceWidget.implicitHeight
            Layout.preferredHeight: performanceWidget.implicitHeight
            icon: "tune"
            iconSize: Constants.sizeXl
            radius: Constants.sizeSm
            bgColor: Theme.bgTertiary
            border.color: Theme.border
            border.width: 1
            onClicked: {
                AppState.pendingSettingsTab = 9;
                AppState.closeWidget("controlCenter");
                AppState.openWidget("minflair_settings");
            }

            ThemedTooltip {
                visible: audioSettings.hovered
                text: "Audio settings"
            }

        }

    }

}
