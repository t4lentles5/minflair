import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

AppGroup {
    title: "Applications"
    icon: "music"
    badge: AudioService.streams.length.toString()
    showDividers: false
    contentSpacing: Constants.sizeSm

    ThemedText {
        visible: AudioService.streams.length === 0
        text: "No applications are playing audio"
        color: Theme.muted
    }

    Repeater {
        model: AudioService.streams

        ColumnLayout {
            required property var modelData
            required property int index

            Layout.fillWidth: true
            spacing: Constants.sizeSm

            Divider {
                Layout.fillWidth: true
                visible: index > 0
            }

            AudioStreamDelegate {
                Layout.fillWidth: true
                node: modelData
            }

        }

    }

}
