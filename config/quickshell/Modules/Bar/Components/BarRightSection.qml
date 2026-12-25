import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar
import qs.Modules.Bar.Components

Rectangle {
    id: root

    property var mainPanelWidget: null
    property var controlCenterWidget: null
    property var notificationsCenterWidget: null
    property var notificationService: null
    property QtObject mainBar: null
    property real sidePadding: Constants.size3Xl
    property real contentMargin: Constants.sizeLg
    readonly property bool roomForMeters: (mainBar?.width ?? 0) >= Constants.barMetersMinWidth && !RecorderService.counting
    readonly property real targetWidth: contentRow.implicitWidth + root.sidePadding

    height: parent ? parent.height : implicitHeight
    width: targetWidth
    color: "transparent"

    RowLayout {
        id: contentRow

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.rightMargin: root.contentMargin
        spacing: Constants.size2Xs

        RecordingIndicator {
            id: recIndicator
            customHeight: Constants.barIndicatorHeight

            Layout.alignment: Qt.AlignVCenter
            visible: RecorderService.counting
        }

        Loader {
            active: SettingsService.barShowMeters && root.roomForMeters
            visible: active
            Layout.rightMargin: Constants.size2Xs
            sourceComponent: BarMeters {}
        }

        TrayCapsule {
            maximumWidth: root.roomForMeters ? Constants.barTrayWidth : Constants.size5Xl
            Layout.rightMargin: Constants.size2Xs
        }

        ControlCenterButton {
            notificationService: root.notificationService
            controlCenterWidget: root.controlCenterWidget
        }

        NotificationsButton {
            notificationService: root.notificationService
            notificationsCenterWidget: root.notificationsCenterWidget
        }

        PowerButton {
            id: powerBtn

            widgetId: "powerMenu"
            Layout.alignment: Qt.AlignVCenter
        }

    }

}
