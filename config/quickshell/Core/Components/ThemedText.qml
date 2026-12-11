import QtQuick
import qs.Core
import qs.Core.Services

Text {
    property int customSize: Constants.sizeSm
    property real fontScale: SettingsService.fontScale

    font.family: Constants.fontFamily
    font.pixelSize: Math.round(customSize * fontScale)
    color: Theme.fg
}
