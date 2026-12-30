import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Utils

Rectangle {
    id: root

    property bool isActive: false
    property string icon: ""
    property string label: ""
    property string subtitle: ""
    property bool hasMenu: false
    property bool available: true
    readonly property bool showArrow: hasMenu && isActive && available
    readonly property bool highlighted: hover.hovered && available

    signal clicked()
    signal menuClicked()

    Accessible.name: label
    Accessible.description: subtitle
    Layout.fillWidth: true
    implicitHeight: Math.max(Constants.size4Xl + 2 * Constants.sizeXs, labels.implicitHeight + 2 * Constants.sizeXs)
    implicitWidth: PanelMetrics.quickTileWidth
    radius: Constants.sizeSm
    color: highlighted ? Theme.bgSecondary : Theme.bgTertiary
    border.width: Constants.hairline
    border.color: Theme.border

    HoverHandler {
        id: hover
    }

    ThemedTooltip {
        visible: hover.hovered && (title.truncated || detail.truncated || !root.available)
        text: root.subtitle ? root.label + " · " + root.subtitle : root.label
    }

    Rectangle {
        id: iconArea

        anchors.left: parent.left
        anchors.leftMargin: Constants.sizeXs
        anchors.verticalCenter: parent.verticalCenter
        width: Constants.size4Xl
        height: width
        radius: width / 2
        color: root.isActive && root.available ? Theme.accent : Theme.bgSecondary
        scale: !root.available ? 1 : body.pressed || toggle.pressed ? Constants.controlPressedScale : hover.hovered ? Constants.controlHoverScale : 1

        SvgIcon {
            anchors.centerIn: parent
            flat: true
            icon: root.icon
            iconSize: Constants.sizeXl
            iconColor: {
                if (!root.available)
                    return Qt.alpha(Theme.fg, Constants.secondaryTextOpacity);

                if (root.isActive)
                    return ColorUtils.isDark(Theme.accent) ? Theme.white : Theme.black;

                return root.highlighted ? Theme.accent : Theme.fg;
            }

            Behavior on iconColor {
                ColorAnimation {
                    duration: Constants.animFast
                }

            }

        }

        Behavior on color {
            ColorAnimation {
                duration: Constants.animFast
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: Constants.animFast
                easing.type: Easing.OutCubic
            }

        }

    }

    ColumnLayout {
        id: labels

        anchors.left: parent.left
        anchors.leftMargin: iconArea.x + iconArea.width + Constants.sizeSm
        anchors.right: parent.right
        anchors.rightMargin: root.showArrow ? Constants.size3Xl : Constants.sizeLg
        anchors.verticalCenter: parent.verticalCenter
        spacing: Constants.size2Xs

        ThemedText {
            id: title

            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: root.label
            font.bold: true
            color: root.available ? Theme.fg : Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
            customSize: Constants.sizeSm
            elide: Text.ElideRight
        }

        ThemedText {
            id: detail

            Layout.fillWidth: true
            Layout.minimumWidth: 0
            visible: text !== ""
            text: root.subtitle
            color: Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
            customSize: Constants.captionSize
            elide: Text.ElideRight
        }

    }

    SvgIcon {
        anchors.right: parent.right
        anchors.rightMargin: Constants.sizeSm
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showArrow
        flat: true
        icon: "chevron-right"
        iconSize: Constants.sizeLg
        iconColor: root.highlighted ? Theme.fg : Theme.muted
    }

    MouseArea {
        id: body

        anchors.fill: parent
        enabled: root.available
        cursorShape: Qt.PointingHandCursor
        onClicked: root.hasMenu && root.isActive ? root.menuClicked() : root.clicked()
    }

    MouseArea {
        id: toggle

        anchors.fill: iconArea
        visible: root.hasMenu
        enabled: root.available
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Behavior on color {
        ColorAnimation {
            duration: Constants.animFast
        }

    }

}
