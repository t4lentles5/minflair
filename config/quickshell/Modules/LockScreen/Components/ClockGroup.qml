import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar.Components

ColumnLayout {
    id: root

    required property bool active
    readonly property real musicHeight: music.visible ? music.anchors.topMargin + music.height : 0

    spacing: Constants.size2Xs

    ThemedText {
        Layout.alignment: Qt.AlignHCenter
        readonly property date now: SystemInfoService.currentTime
        text: SettingsService.clock24h ? Qt.formatTime(now, "HH:mm")
                                      : (now.getHours() % 12 || 12) + Qt.formatTime(now, ":mm")
        customSize: Constants.lockClockSize
        font.weight: Font.Light
    }

    Item {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: dateLabel.implicitWidth
        implicitHeight: dateLabel.implicitHeight

        ThemedText {
            id: dateLabel
            text: Qt.formatDate(SystemInfoService.currentTime, "dddd, d MMMM")
            customSize: Constants.sizeMd
            font.letterSpacing: Constants.sectionLetterSpacing
        }

        RowLayout {
            id: music
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: Constants.sizeMd
            spacing: Constants.sizeXs
            opacity: !root.active && MprisService.isPlaying && track.text.length ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                NumberAnimation { duration: Constants.animNormal }
            }

            MiniCavaBars {
                maxBarHeight: Constants.sizeSm
                isPlaying: visible && MprisService.isPlaying
            }

            ThemedText {
                id: track
                Layout.maximumWidth: Constants.lockInputWidth - Constants.size3Xl
                text: MprisService.activePlayer?.trackTitle?.trim() || ""
                textFormat: Text.PlainText
                maximumLineCount: 1
                elide: Text.ElideRight
            }
        }
    }
}
