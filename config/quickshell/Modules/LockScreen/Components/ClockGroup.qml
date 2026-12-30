import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar.Components

ColumnLayout {
    id: root

    required property int inputWidth
    required property bool active
    readonly property real musicHeight: music.visible ? music.anchors.topMargin + music.height : 0

    spacing: Constants.size2Xs

    ThemedText {
        Layout.alignment: Qt.AlignHCenter
        text: SystemInfoService.clockTime
        customSize: Constants.size5Xl * 2 + Constants.sizeLg
        font.weight: Font.Light
    }

    Item {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: dateLabel.implicitWidth
        implicitHeight: dateLabel.implicitHeight

        ThemedText {
            id: dateLabel

            text: SystemInfoService.longDate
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

            MiniCavaBars {
                maxBarHeight: Constants.sizeSm
                isPlaying: visible && MprisService.isPlaying
            }

            ThemedText {
                id: track

                Layout.maximumWidth: root.inputWidth - Constants.size3Xl
                text: MprisService.trackTitle
                textFormat: Text.PlainText
                maximumLineCount: 1
                elide: Text.ElideRight
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Constants.animNormal
                }

            }

        }

    }

}
