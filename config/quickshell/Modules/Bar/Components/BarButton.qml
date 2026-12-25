import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Rectangle {
    id: root

    property var widget: null
    property string widgetId: ""
    property string icon: ""
    property int iconSize: Constants.sizeLg
    property int fontSize: Constants.sizeSm
    property color iconColor: Theme.fg
    property bool hasBackground: false
    property color backgroundColor: Theme.bgSecondary
    property color hoverBackgroundColor: Theme.bgTertiary
    readonly property int buttonHeight: DisplayProfileService.gameModeActive ? SettingsService.barWidgetHeight : Constants.barIndicatorHeight

    implicitHeight: hasBackground ? buttonHeight : (svgIcon.implicitHeight > 0 ? svgIcon.implicitHeight : iconSize)
    implicitWidth: hasBackground ? height : (svgIcon.implicitWidth > 0 ? svgIcon.implicitWidth : iconSize)
    Layout.preferredHeight: implicitHeight
    Layout.preferredWidth: implicitWidth
    radius: DisplayProfileService.gameModeActive ? 0 : (hasBackground ? height / 2 : Constants.sizeLg)
    color: hasBackground ? ((mouseArea.containsMouse || mouseArea.pressed) ? hoverBackgroundColor : backgroundColor) : "transparent"
    border.width: DisplayProfileService.gameModeActive && hasBackground ? Constants.hairline : 0
    border.color: Theme.border
    scale: DisplayProfileService.gameModeActive ? 1 : mouseArea.pressed ? Constants.controlPressedScale : (!hasBackground && mouseArea.containsMouse ? 1.05 : 1)

    SvgIcon {
        id: svgIcon

        anchors.centerIn: parent
        icon: root.icon
        iconSize: root.iconSize
        flat: true
        iconColor: (!root.hasBackground && mouseArea.containsMouse) ? Theme.accent : root.iconColor
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        anchors.margins: root.hasBackground ? (root.buttonHeight - SettingsService.barWidgetHeight) / 2 : 0
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.widgetId !== "")
                AppState.toggleWidget(root.widgetId);
            else if (root.widget)
                root.widget.isOpen = !root.widget.isOpen;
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
