import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Rectangle {
    id: root

    property bool clickable: true
    property bool isHovered: mouseArea.containsMouse
    property bool isPressed: mouseArea.pressed

    color: "transparent"
    implicitWidth: mainLayout.implicitWidth
    implicitHeight: mainLayout.implicitHeight
    width: implicitWidth
    height: implicitHeight
    scale: DisplayProfileService.gameModeActive ? 1 : (isPressed ? 0.95 : (isHovered ? 1.02 : 1))

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        enabled: root.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton
        onClicked: AppState.toggleWidget("calendar")
    }

    RowLayout {
        id: mainLayout

        anchors.centerIn: parent
        spacing: 0

        ThemedText {
            text: SystemInfoService.clockTime
            customSize: DisplayProfileService.gameModeActive ? Constants.sizeMd : Constants.sizeSm
            font.weight: Font.DemiBold
            font.features: ({
                "tnum": 1
            })
        }

        ThemedText {
            visible: SettingsService.clockSeconds
            text: Qt.formatDateTime(SystemInfoService.currentTime, ":ss")
            font.features: ({
                "tnum": 1
            })
            color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
        }

        ThemedText {
            visible: !SettingsService.clock24h
            text: " " + SystemInfoService.clockPeriod
            font.weight: Font.DemiBold
        }

        Rectangle {
            visible: SettingsService.clockShowDate
            implicitWidth: Constants.hairline
            implicitHeight: Constants.sizeSm
            color: Theme.border
            Layout.leftMargin: Constants.sizeXs
            Layout.rightMargin: Constants.sizeXs
        }

        ThemedText {
            visible: SettingsService.clockShowDate
            text: SystemInfoService.clockDate
            font.weight: Font.Medium
            color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: Constants.animFast
            easing.type: Easing.OutBack
        }

    }

}
