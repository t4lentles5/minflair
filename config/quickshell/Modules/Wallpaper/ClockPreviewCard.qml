import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Controls.AbstractButton {
    id: card

    required property bool selected
    property bool inverted: false
    property int previewHeight: Constants.size5Xl

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: previewHeight + topPadding + bottomPadding
    padding: Constants.size2Xs
    bottomPadding: caption.height + Constants.sizeSm
    hoverEnabled: true
    scale: down ? Constants.controlPressedScale : 1
    Accessible.name: text
    Accessible.checkable: true
    Accessible.checked: selected

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    Behavior on scale {
        NumberAnimation {
            duration: Constants.animUltraFast
        }

    }

    background: Rectangle {
        radius: Constants.sizeSm
        color: card.down ? Theme.bgPressed : card.hovered ? Theme.bgHover : Theme.bgSecondary
        border.width: card.selected || card.visualFocus ? 2 : Constants.hairline
        border.color: card.selected || card.visualFocus ? Theme.accent : card.hovered ? Theme.muted : Theme.border

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: card.padding
            height: card.previewHeight
            radius: Constants.sizeXs
            color: card.inverted ? Theme.fg : Theme.opaqueBg
        }

        Row {
            id: caption

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Constants.sizeXs
            spacing: Constants.size2Xs

            SvgIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: card.selected
                flat: true
                icon: "check"
                iconSize: Constants.sizeSm
                iconColor: Theme.accent
            }

            ThemedText {
                text: card.text
                customSize: Constants.captionSize
                font.weight: card.selected ? Font.Bold : Font.Medium
                width: Math.min(implicitWidth, Math.max(1, card.width - Constants.sizeSm - (card.selected ? Constants.sizeLg : 0)))
                elide: Text.ElideRight
            }

        }

        Behavior on color {
            ColorAnimation {
                duration: Constants.animFast
            }

        }

    }

}
