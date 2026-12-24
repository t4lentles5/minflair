import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar.Components

Item {
    id: root

    property bool clickable: true

    implicitWidth: clockRow.implicitWidth
    implicitHeight: clockRow.implicitHeight
    width: implicitWidth
    height: implicitHeight

    RowLayout {
        id: clockRow

        anchors.centerIn: parent
        spacing: RecorderService.counting ? Constants.sizeXs : 0

        Item {
            id: clockBox

            implicitWidth: clockDateLayout.implicitWidth
            implicitHeight: clockDateLayout.implicitHeight
            width: implicitWidth
            height: implicitHeight
            Layout.preferredWidth: implicitWidth
            Layout.preferredHeight: implicitHeight
            Layout.alignment: Qt.AlignVCenter

            RowLayout {
                id: clockDateLayout

                anchors.fill: parent
                spacing: Constants.size2Xs

                ThemedText {
                    id: baseTimeText

                    text: SystemInfoService.clockTime
                    font.bold: true
                    Layout.alignment: Qt.AlignVCenter
                }

                ThemedText {
                    id: secondsText

                    text: Qt.formatDateTime(SystemInfoService.currentTime, ":ss")
                    font.bold: true
                    color: Theme.muted
                    visible: SettingsService.clockSeconds
                    Layout.alignment: Qt.AlignVCenter
                }

                ThemedText {
                    id: apText

                    text: SystemInfoService.clockPeriod
                    font.bold: true
                    color: Theme.accent
                    visible: !SettingsService.clock24h
                    Layout.alignment: Qt.AlignVCenter
                }

                ThemedText {
                    id: dateSeparator

                    text: "•"
                    customSize: Constants.sizeXs - 2
                    color: Theme.muted
                    visible: SettingsService.clockShowDate
                    Layout.alignment: Qt.AlignVCenter
                }

                ThemedText {
                    id: dateText

                    text: SystemInfoService.clockDate
                    color: Theme.muted
                    font.bold: true
                    visible: SettingsService.clockShowDate
                    Layout.alignment: Qt.AlignVCenter
                }

            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                enabled: root.clickable
                onClicked: AppState.toggleWidget("calendar")
            }

        }

        RecordingIndicator {
            id: recIndicator

            customHeight: Constants.size2Xl
            Layout.alignment: Qt.AlignVCenter
        }

    }

}
