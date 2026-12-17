import QtQuick
import QtQuick.Shapes
import qs.Core

Item {
    id: root

    property real progress: 0
    property real sweep: 359.99
    property real start: -90
    property color trackColor: Theme.border
    property color accentColor: Theme.accent
    property int thickness: Constants.sizeXs
    property int diameter: 200
    readonly property real radius: Math.max(0, Math.min(width, height) / 2 - thickness / 2)

    implicitWidth: diameter
    implicitHeight: diameter

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // Inactive track
        ShapePath {
            strokeColor: root.trackColor
            strokeWidth: root.thickness
            fillColor: Qt.alpha(Theme.bg, 0)
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: root.start
                sweepAngle: root.sweep
            }

        }

        // Progress
        ShapePath {
            strokeColor: root.progress > 0.0001 ? root.accentColor : Qt.alpha(Theme.bg, 0)
            strokeWidth: root.thickness
            fillColor: Qt.alpha(Theme.bg, 0)
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: root.start
                sweepAngle: root.sweep * Math.max(0, Math.min(1, root.progress))
            }

        }

    }

}
