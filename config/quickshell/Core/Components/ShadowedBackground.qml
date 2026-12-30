import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Core.Services

Rectangle {
    id: root

    property color backgroundColor: Theme.bg
    property bool enableShadow: true

    color: backgroundColor
    antialiasing: true

    // Only the shadow is masked. The panel always paints its own theme color.
    Item {
        readonly property int padding: CompositorService.shellShadowRange + CompositorService.shellShadowSpread

        anchors.fill: parent
        anchors.margins: -padding
        z: -1
        visible: root.enableShadow && CompositorService.shadowsActive && root.color.a > 0
        layer.enabled: visible && root.color.a < 1

        ThemedShadow {
            id: shadow

            anchors.centerIn: parent
            width: root.width
            height: root.height
            radius: root.radius
        }

        layer.effect: MultiEffect {
            maskEnabled: true
            maskInverted: true
            // Preserve fractional coverage along the rounded edge.
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1

            maskSource: ShaderEffectSource {
                visible: false

                sourceItem: Item {
                    width: shadow.parent.width
                    height: shadow.parent.height

                    Rectangle {
                        anchors.centerIn: parent
                        width: root.width
                        height: root.height
                        radius: root.radius
                        antialiasing: true
                        color: Theme.white
                    }

                }

            }

        }

    }

}
