import QtQuick
import QtQuick.Layouts
import qs.Core

RowLayout {
    id: root

    required property string title
    required property string icon
    property string statusText: ""

    Layout.fillWidth: true
    Layout.leftMargin: Constants.sizeLg
    Layout.rightMargin: Constants.sizeLg
    Layout.topMargin: Constants.sizeLg
    Layout.minimumHeight: Constants.appNavRowHeight
    spacing: Constants.sizeSm

    SvgIcon {
        icon: root.icon
        iconSize: Constants.size2Xl
        iconColor: Theme.accent
        flat: true
    }

    ThemedText {
        Layout.fillWidth: true
        text: root.title
        customSize: Constants.sizeXl
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }

    ThemedText {
        visible: root.statusText !== ""
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        horizontalAlignment: Text.AlignRight
        text: root.statusText
        color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
        elide: Text.ElideRight
    }

}
