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
    property color endColor: accentColor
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

        // A filled arc allows a conical gradient to follow the sweep.
        ShapePath {
            id: arc

            readonly property real span: root.sweep * Math.max(0, Math.min(1, root.progress))
            readonly property real end: root.start + span
            readonly property real cap: root.thickness / 2
            readonly property real cx: root.width / 2
            readonly property real cy: root.height / 2
            readonly property real gap: (360 - root.sweep) / 720

            // Overlapping round caps must stay filled when the arc reaches a full turn.
            fillRule: ShapePath.WindingFill
            strokeWidth: -1

            PathAngleArc {
                centerX: arc.cx
                centerY: arc.cy
                radiusX: root.radius + arc.cap
                radiusY: radiusX
                startAngle: root.start
                sweepAngle: arc.span
            }

            PathAngleArc {
                moveToStart: false
                centerX: arc.cx + root.radius * Math.cos(arc.end * Math.PI / 180)
                centerY: arc.cy + root.radius * Math.sin(arc.end * Math.PI / 180)
                radiusX: arc.cap
                radiusY: arc.cap
                startAngle: arc.end
                sweepAngle: arc.span > 0 ? 180 : 0
            }

            PathAngleArc {
                moveToStart: false
                centerX: arc.cx
                centerY: arc.cy
                radiusX: root.radius - arc.cap
                radiusY: radiusX
                startAngle: arc.end
                sweepAngle: -arc.span
            }

            PathAngleArc {
                moveToStart: false
                centerX: arc.cx + root.radius * Math.cos(root.start * Math.PI / 180)
                centerY: arc.cy + root.radius * Math.sin(root.start * Math.PI / 180)
                radiusX: arc.cap
                radiusY: arc.cap
                startAngle: root.start + 180
                sweepAngle: arc.span > 0 ? 180 : 0
            }

            fillGradient: ConicalGradient {
                centerX: arc.cx
                centerY: arc.cy
                angle: -root.start + arc.gap * 360

                GradientStop {
                    position: arc.gap
                    color: root.endColor
                }

                GradientStop {
                    position: 1 - arc.gap
                    color: root.accentColor
                }

            }

        }

    }

}
