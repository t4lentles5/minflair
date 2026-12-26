import QtQuick
import qs.Core
import qs.Core.Components

SvgIcon {
    icon: "picture"
    isCircle: true
    bgColor: Qt.alpha(Theme.opaqueBg, Constants.secondaryIconOpacity)

    Behavior on opacity {
        NumberAnimation {
            duration: Constants.animFast
        }

    }

}
