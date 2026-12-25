import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Rectangle {
    id: root

    property var notificationService: null
    property var notificationsCenterWidget: null
    property bool isHovered: mouseArea.containsMouse
    property bool isPressed: mouseArea.pressed
    readonly property bool isActive: AppState.isWidgetOpen("notificationsCenter")

    implicitHeight: DisplayProfileService.gameModeActive ? SettingsService.barWidgetHeight : Constants.barIndicatorHeight
    implicitWidth: height
    width: implicitWidth
    height: implicitHeight
    Layout.preferredHeight: implicitHeight
    Layout.preferredWidth: implicitWidth
    Layout.alignment: Qt.AlignVCenter
    color: isActive ? Theme.accent : isHovered ? Theme.bgHover : Theme.bgSecondary
    radius: DisplayProfileService.gameModeActive ? 0 : height / 2
    visible: true
    scale: !DisplayProfileService.gameModeActive && isPressed ? Constants.controlPressedScale : 1

    NotificationsIcon {
        id: notifIcon

        anchors.centerIn: parent
        notificationService: root.notificationService
        iconColor: root.isActive ? Theme.opaqueBg : ((notificationService && notificationService.dndEnabled) ? Theme.muted : Theme.fg)

        Behavior on iconColor {
            ColorAnimation {
                duration: Constants.animFast
            }

        }

    }

    MouseArea {
        id: mouseArea

        z: 10
        anchors.fill: parent
        anchors.margins: (root.implicitHeight - SettingsService.barWidgetHeight) / 2
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            AppState.toggleWidget("notificationsCenter");
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: Constants.animFast
        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: Constants.animFast
            easing.type: Easing.OutBack
        }

    }

}
