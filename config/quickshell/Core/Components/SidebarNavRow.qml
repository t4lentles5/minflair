import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Rectangle {
    id: rowRoot

    property int iconSize: 15
    property string iconName: ""
    property string labelText: ""
    property string statusText: ""
    property bool isActive: false
    readonly property color foreground: isActive || hoverHandler.hovered ? Theme.fg : Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)

    signal rowClicked()

    Layout.fillWidth: true
    Layout.preferredHeight: Constants.size3Xl
    radius: Constants.sizeXs
    scale: tapHandler.pressed ? 0.98 : 1
    color: isActive ? Theme.bgSelected : (hoverHandler.hovered ? Theme.bgSecondary : Qt.alpha(Theme.bg, 0))

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Constants.sizeSm
        anchors.rightMargin: Constants.sizeSm
        spacing: Constants.sizeXs

        SvgIcon {
            icon: rowRoot.iconName
            iconSize: rowRoot.iconSize
            flat: true
            iconColor: rowRoot.foreground

            Behavior on iconColor {
                ColorAnimation {
                    duration: Constants.animFast
                }

            }

        }

        ThemedText {
            text: rowRoot.labelText
            font.weight: rowRoot.isActive ? Font.DemiBold : Font.Normal
            color: rowRoot.foreground
            elide: Text.ElideRight
            Layout.fillWidth: true

            Behavior on color {
                ColorAnimation {
                    duration: Constants.animFast
                }

            }

        }

        Rectangle {
            visible: rowRoot.statusText !== ""
            implicitHeight: Constants.sizeLg + 2
            implicitWidth: Math.max(statusLabel.implicitWidth + 10, 18)
            radius: height / 2
            color: Theme.bgSecondary
            Layout.alignment: Qt.AlignVCenter

            ThemedText {
                id: statusLabel

                anchors.centerIn: parent
                text: rowRoot.statusText
                customSize: Constants.sizeXs + 2
                font.weight: rowRoot.isActive ? Font.Bold : Font.Normal
                color: rowRoot.foreground
            }

        }

    }

    HoverHandler {
        id: hoverHandler

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: tapHandler

        onTapped: rowRoot.rowClicked()
    }

    Behavior on color {
        ColorAnimation {
            duration: Constants.animFast
        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: Constants.animFast
            easing.type: Easing.OutQuart
        }

    }

}
