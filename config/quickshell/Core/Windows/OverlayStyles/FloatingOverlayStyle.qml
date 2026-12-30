import QtQuick
import qs.Core
import qs.Core.Components

Item {
    id: root

    property var widget
    readonly property bool isOpen: widget ? widget.isOpen : false
    readonly property real preferredWidth: widget ? widget.smoothPreferredWidth : 0
    readonly property real preferredHeight: widget ? widget.smoothPreferredHeight : 0
    readonly property color backgroundColor: widget ? widget.backgroundColor : Theme.bg
    readonly property real windowRadius: widget ? widget.smoothWindowRadius : 0
    readonly property real contentPadding: widget ? widget.smoothContentPadding : 0
    readonly property bool positionAtBottom: widget ? widget.positionAtBottom : false
    property alias contentSlot: contentLayoutContainer
    readonly property real blurRadius: floatingBg.radius
    property alias container: mainContainer
    property bool isHandover: false
    property bool isClosing: false
    readonly property real bounceProgress: widget ? widget.bounceProgress : 0

    anchors.fill: parent

    Item {
        id: mainContainer

        readonly property real closedY: root.height > 0 ? (root.height + 20) : 1200
        readonly property real targetY: positionAtBottom ? Math.round(root.height - preferredHeight - (root.widget ? root.widget.bottomOffset : Constants.sizeXs)) : Math.round((root.height - preferredHeight) / 2)

        width: Math.round(preferredWidth)
        height: Math.round(preferredHeight)
        anchors.horizontalCenter: parent.horizontalCenter
        transformOrigin: positionAtBottom ? Item.Bottom : Item.Center
        y: positionAtBottom ? Math.round(closedY + (targetY - closedY) * bounceProgress) : Math.round(targetY + (1 - bounceProgress) * 20)
        scale: positionAtBottom ? 1 : (0.96 + 0.04 * bounceProgress)

        ShadowedBackground {
            id: floatingBg

            anchors.fill: parent
            radius: Math.round(root.windowRadius)
            backgroundColor: root.backgroundColor
            enableShadow: root.widget ? root.widget.enableShadow : true
        }

        // Keep controls outside the translucent background layer.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Item {
            id: contentLayoutContainer

            anchors.fill: parent
            anchors.margins: root.contentPadding
            clip: true
        }

    }

}
