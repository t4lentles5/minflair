import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Card {
    id: root

    property bool isVisible: false

    Layout.fillWidth: true
    contentPadding: Constants.sizeSm
    implicitHeight: sliders.implicitHeight + 2 * contentPadding

    ColumnLayout {
        id: sliders

        anchors.fill: parent
        spacing: Constants.sizeSm

        BrightnessSlider {
            variant: ThemedSlider.Circular
            isVisible: root.isVisible
        }

        AudioVolumeSlider {
            variant: ThemedSlider.Circular
        }

        AudioVolumeSlider {
            variant: ThemedSlider.Circular
            input: true
        }

    }

}
