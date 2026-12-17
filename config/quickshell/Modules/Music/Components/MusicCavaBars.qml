import QtQuick
import qs.Core

Item {
    id: root

    required property var samples
    required property real progress
    required property bool playing

    implicitHeight: Constants.size3Xl

    Row {
        anchors.fill: parent
        spacing: Constants.size3Xs

        Repeater {
            id: bars
            model: 36

            Item {
                id: slot

                required property int index
                readonly property real amplitude: root.playing ? Math.max(0, Math.min(1, (root.samples?.[index] ?? 0) / 100)) : 0
                readonly property color playedColor: Qt.tint(Theme.accent, Qt.alpha(Theme.accentComplementary, index / (bars.model - 1)))
                readonly property real fill: Math.max(0, Math.min(1, root.progress * bars.count - index))

                width: Math.max(0, (root.width - (bars.count - 1) * parent.spacing) / bars.count)
                height: root.height

                Rectangle {
                    // Keep the midpoint fixed even when the animated height is fractional.
                    y: (slot.height - height) / 2
                    width: slot.width
                    height: Constants.size3Xs + slot.amplitude * Constants.sizeXl
                    radius: Math.min(width, height) / 2
                    antialiasing: true
                    color: Qt.tint(Theme.muted, Qt.alpha(slot.playedColor, slot.fill))

                    Behavior on height {
                        enabled: root.visible && Constants.durationFactor > 0
                        NumberAnimation {
                            duration: root.playing ? Constants.animUltraFast : Constants.animNormal
                            easing.type: Easing.OutQuad
                        }
                    }
                }
            }
        }
    }
}
