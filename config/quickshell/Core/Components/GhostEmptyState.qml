import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

ColumnLayout {
    id: root

    property string text: "Nothing here..."
    property string description: ""
    property string icon: "ghost"
    property color iconColor: Theme.muted
    property bool compact: false
    property bool isAnimating: visible && !compact

    spacing: Constants.sizeXs

    SvgIcon {
        icon: root.icon
        iconColor: root.iconColor
        iconSize: root.compact ? Constants.size2Xl : Constants.size4Xl
        flat: true
        Layout.alignment: Qt.AlignHCenter

        transform: Translate {

            SequentialAnimation on y {
                running: root.visible && root.isAnimating && Constants.durationFactor > 0
                loops: Animation.Infinite

                NumberAnimation {
                    from: 0
                    to: -Constants.size2Xs
                    duration: Constants.animExpressive * 3
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    from: -Constants.size2Xs
                    to: 0
                    duration: Constants.animExpressive * 3
                    easing.type: Easing.InOutSine
                }

            }

        }

    }

    ThemedText {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: root.text
        color: Theme.fg
        font.weight: Font.DemiBold
        customSize: root.compact ? Constants.sizeSm : Constants.sizeMd
    }

    ThemedText {
        Layout.fillWidth: true
        visible: root.description !== ""
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: root.description
        color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
    }

}
