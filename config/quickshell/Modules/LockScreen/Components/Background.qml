import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Core.Components
import qs.Core.Utils

Rectangle {
    id: bgRect

    property bool isDark: ColorUtils.isDark(Theme.bg)

    color: Theme.bg
    opacity: 1

    WallpaperStill {
        anchors.fill: parent
        layer.enabled: true

        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1
            blurMax: Constants.size5Xl
        }

    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        opacity: 0.7
    }

}
