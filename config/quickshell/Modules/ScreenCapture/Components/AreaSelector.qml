import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core

PanelWindow {
    id: root

    required property ShellScreen modelData

    signal selected(string geometry)
    signal cancelled()

    screen: modelData
    color: Qt.alpha(Theme.bg, 0)
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    MouseArea {
        id: pointer

        property point origin
        readonly property int px: Math.round(mouseX)
        readonly property int py: Math.round(mouseY)
        readonly property int leftEdge: Math.min(origin.x, px)
        readonly property int topEdge: Math.min(origin.y, py)
        readonly property int spanX: Math.abs(px - origin.x)
        readonly property int spanY: Math.abs(py - origin.y)

        anchors.fill: parent
        focus: true
        hoverEnabled: true
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        Keys.onEscapePressed: root.cancelled()
        onPressed: (mouse) => {
            if (mouse.button === Qt.RightButton)
                root.cancelled();
            else
                origin = Qt.point(px, py);
        }
        onReleased: (mouse) => {
            if (mouse.button === Qt.LeftButton && spanX && spanY)
                root.selected((root.screen.x + leftEdge) + "," + (root.screen.y + topEdge) + " " + spanX + "x" + spanY);
            else
                root.cancelled();
        }

        Rectangle {
            color: Qt.alpha(Theme.black, Constants.captureDimOpacity)
            width: pointer.width
            height: pointer.pressed ? selection.y : pointer.height
        }

        Rectangle {
            color: Qt.alpha(Theme.black, Constants.captureDimOpacity)
            visible: pointer.pressed
            y: selection.y + selection.height
            width: pointer.width
            height: pointer.height - y
        }

        Rectangle {
            color: Qt.alpha(Theme.black, Constants.captureDimOpacity)
            visible: pointer.pressed
            y: selection.y
            width: selection.x
            height: selection.height
        }

        Rectangle {
            color: Qt.alpha(Theme.black, Constants.captureDimOpacity)
            visible: pointer.pressed
            x: selection.x + selection.width
            y: selection.y
            width: pointer.width - x
            height: selection.height
        }

        Guide {
            vertical: true
            x: pointer.px
            visible: pointer.containsMouse || pointer.pressed
        }

        Guide {
            vertical: false
            y: pointer.py
            visible: pointer.containsMouse || pointer.pressed
        }

        Guide {
            vertical: true
            x: pointer.origin.x
            visible: pointer.pressed
        }

        Guide {
            vertical: false
            y: pointer.origin.y
            visible: pointer.pressed
        }

        Item {
            id: selection

            visible: pointer.pressed
            x: pointer.leftEdge
            y: pointer.topEdge
            width: pointer.spanX
            height: pointer.spanY
        }

        Rectangle {
            visible: pointer.pressed
            width: dimensions.implicitWidth + Constants.sizeSm
            height: dimensions.implicitHeight + Constants.sizeXs
            radius: Constants.size2Xs
            color: Theme.bgSecondary
            x: Math.max(0, Math.min(pointer.width - width, pointer.px + Constants.sizeSm))
            y: pointer.py > height + Constants.sizeSm ? pointer.py - height - Constants.sizeSm : pointer.py + Constants.sizeSm

            Text {
                id: dimensions

                anchors.centerIn: parent
                text: pointer.spanX + " × " + pointer.spanY
                color: Theme.fg
                font.family: Constants.fontFamily
                font.pixelSize: Constants.sizeSm
            }

        }

        component Guide: Rectangle {
            required property bool vertical

            width: vertical ? Constants.hairline : pointer.width
            height: vertical ? pointer.height : Constants.hairline
            color: Qt.alpha(Theme.fg, Constants.captureGuideOpacity)
        }

    }

}
