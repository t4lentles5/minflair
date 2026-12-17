import QtQuick
import qs.Core

Rectangle {
    id: root

    required property real position
    property color fillColor: Theme.accent
    property color endColor: fillColor
    property int motionDuration: Constants.animFast
    property int motionEasing: Easing.OutCubic
    property real displayPosition: Math.max(0, Math.min(1, position))

    implicitHeight: Constants.sizeXs
    radius: height / 2
    color: Theme.bgSecondary

    Rectangle {
        height: parent.height
        width: parent.width * root.displayPosition
        radius: parent.radius

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: root.fillColor

                Behavior on color {
                    ColorAnimation {
                        duration: Constants.animFast
                    }

                }

            }

            GradientStop {
                position: 1
                color: root.endColor

                Behavior on color {
                    ColorAnimation {
                        duration: Constants.animFast
                    }

                }

            }

        }

    }

    Behavior on displayPosition {
        enabled: root.motionDuration > 0

        NumberAnimation {
            duration: root.motionDuration
            easing.type: root.motionEasing
        }

    }

}
