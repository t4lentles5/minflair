import QtQuick
import qs.Core
import qs.Core.Components

Rectangle {
    id: root

    property string text: ""
    property string icon: ""
    property color textColor: primary ? Theme.opaqueBg : Theme.fg
    property bool primary: false
    property bool disabled: false
    property alias mouseArea: buttonMouse

    signal clicked()

    implicitWidth: buttonLayout.implicitWidth + Constants.sizeLg * 2
    implicitHeight: buttonLayout.implicitHeight + Constants.sizeLg
    radius: Constants.sizeSm
    color: disabled ? Theme.bgSecondary : buttonMouse.pressed ? Theme.bgPressed : buttonMouse.containsMouse ? Theme.bgHover : Theme.bgSelected
    scale: (buttonMouse.pressed && !root.disabled) ? Constants.controlPressedScale : 1
    border.width: primary || disabled ? 0 : Constants.hairline
    border.color: !disabled && (buttonMouse.containsMouse || buttonMouse.pressed) ? Theme.muted : Theme.border
    gradient: primary && !disabled ? primaryFill : null

    Gradient {
        id: primaryFill

        orientation: Gradient.Horizontal

        GradientStop {
            position: 0
            color: Theme.accent
        }

        GradientStop {
            position: 1
            color: Theme.accentComplementary
        }

    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Theme.white
        opacity: root.primary && buttonMouse.containsMouse && !root.disabled ? Theme.bgAccent.a : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Constants.animUltraFast
            }

        }

    }

    Row {
        id: buttonLayout

        anchors.centerIn: parent
        spacing: Constants.sizeXs
        scale: root.enabled && !root.disabled && buttonMouse.containsMouse && !buttonMouse.pressed ? Constants.buttonContentHoverScale : 1

        SvgIcon {
            visible: root.icon !== ""
            icon: root.icon
            iconSize: Constants.sizeLg
            iconColor: root.disabled ? Theme.muted : root.textColor
            flat: true
            anchors.verticalCenter: parent.verticalCenter
        }

        ThemedText {
            text: root.text
            font.bold: true
            color: root.disabled ? Theme.muted : root.textColor
            visible: root.text !== ""
            anchors.verticalCenter: parent.verticalCenter
        }

        Behavior on scale {
            NumberAnimation {
                duration: Constants.animUltraFast
                easing.type: Easing.OutCubic
            }

        }

    }

    MouseArea {
        id: buttonMouse

        anchors.fill: parent
        hoverEnabled: !root.disabled
        cursorShape: root.disabled ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: {
            if (!root.disabled)
                root.clicked();

        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: buttonMouse.pressed ? Constants.animUltraFast : Constants.animFast
            easing.type: Easing.OutCubic
        }

    }

    Behavior on color {
        ColorAnimation {
            duration: Constants.animFast
        }

    }

    Behavior on border.color {
        ColorAnimation {
            duration: Constants.animFast
        }

    }

}
