import QtQuick
import QtQuick.Layouts
import qs.Core

ThemedText {
    property int sectionTopMargin: 0

    customSize: Constants.captionSize
    font.weight: Font.DemiBold
    color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
    Layout.leftMargin: Constants.sizeSm
    Layout.topMargin: sectionTopMargin
    Layout.bottomMargin: Constants.sizeXs
}
