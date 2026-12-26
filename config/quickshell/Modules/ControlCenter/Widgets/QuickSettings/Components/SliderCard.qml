import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Card {
    id: root

    property bool isVisible: false

    Layout.fillWidth: true
    cardRadius: Constants.panelCardRadius
    contentPadding: Constants.panelCardPadding
    implicitHeight: sliders.implicitHeight + 2 * contentPadding

    ColumnLayout {
        id: sliders

        anchors.fill: parent
        spacing: Constants.sizeSm

        BrightnessSlider {
            variant: ThemedSlider.Circular
            iconBackground: Theme.bgSecondary
            endColor: Theme.accentComplementary
            isVisible: root.isVisible
        }

        AudioVolumeSlider {
            variant: ThemedSlider.Circular
            iconBackground: Theme.bgSecondary
            endColor: Theme.accentComplementary
        }

        AudioVolumeSlider {
            variant: ThemedSlider.Circular
            iconBackground: Theme.bgSecondary
            endColor: Theme.accentComplementary
            input: true
        }

    }

}
