import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Card {
    Layout.fillWidth: true
    contentPadding: Constants.sizeSm
    backgroundColor: surfaceHover.hovered ? Theme.bgSecondary : Theme.bgTertiary

    HoverHandler { id: surfaceHover }
}
