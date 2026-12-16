import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Rectangle {
    id: root

    property bool isActive: false
    property string icon: ""
    property string label: ""
    property string subtitle: ""
    property bool hasMenu: false

    signal clicked()
    signal menuClicked()

    implicitHeight: hasMenu ? 64 : 60
    implicitWidth: hasMenu ? 200 : 88
    radius: Constants.sizeSm
    border.width: 1
    border.color: Theme.border
    color: hover.hovered ? Theme.bgSecondary : Theme.bgTertiary

    HoverHandler { id: hover }

    ThemedTooltip {
        visible: hover.hovered && root.subtitle !== "" && (!root.hasMenu || detail.truncated)
        text: root.label + " · " + root.subtitle
    }

    Item {
        id: iconArea

        anchors.left: root.hasMenu ? parent.left : undefined
        anchors.leftMargin: Constants.sizeXs
        anchors.horizontalCenter: root.hasMenu ? undefined : parent.horizontalCenter
        anchors.verticalCenter: root.hasMenu ? parent.verticalCenter : undefined
        anchors.top: root.hasMenu ? undefined : parent.top
        anchors.topMargin: Constants.size2Xs
        width: root.hasMenu ? 36 : Constants.size3Xl
        height: width
        SvgIcon {
            anchors.centerIn: parent
            flat: true
            icon: root.icon
            iconSize: Constants.sizeXl
            iconColor: root.isActive ? Theme.accent : Theme.muted

            Behavior on iconColor {
                ColorAnimation { duration: Constants.animFast }
            }
        }
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.leftMargin: root.hasMenu ? iconArea.x + iconArea.width + Constants.sizeXs : Constants.size2Xs
        anchors.right: parent.right
        anchors.rightMargin: root.hasMenu ? Constants.size3Xl : Constants.size2Xs
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: root.hasMenu ? 0 : Constants.sizeSm
        spacing: Constants.size3Xs

        ThemedText {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: root.label
            font.bold: root.hasMenu
            color: root.hasMenu || root.isActive || hover.hovered ? Theme.fg : Theme.muted
            customSize: Constants.sizeSm
            horizontalAlignment: root.hasMenu ? Text.AlignLeft : Text.AlignHCenter
            elide: Text.ElideRight
        }

        ThemedText {
            id: detail

            Layout.fillWidth: true
            Layout.minimumWidth: 0
            visible: root.hasMenu && text !== ""
            text: root.subtitle
            color: Theme.muted
            customSize: Constants.sizeSm
            elide: Text.ElideRight
        }
    }

    SvgIcon {
        anchors.right: parent.right
        anchors.rightMargin: Constants.sizeSm
        anchors.verticalCenter: parent.verticalCenter
        visible: root.hasMenu && root.isActive
        flat: true
        icon: "chevron-right"
        iconSize: Constants.sizeLg
        iconColor: hover.hovered ? Theme.fg : Theme.muted
    }

    MouseArea {
        id: body

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.hasMenu && root.isActive ? root.menuClicked() : root.clicked()
    }

    MouseArea {
        id: toggle

        anchors.fill: iconArea
        visible: root.hasMenu
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Behavior on color {
        ColorAnimation { duration: Constants.animFast }
    }
}
