import QtQuick
import qs.Core

Item {
    id: root

    required property real aspectRatio
    property real positionX: 0.5
    property real positionY: 0.5
    property real inset: 0
    property bool circular: false
    property bool animate: false
    readonly property alias frame: outline
    readonly property real availableWidth: Math.max(0, width - 2 * inset)
    readonly property real availableHeight: Math.max(0, height - 2 * inset)

    // Shade only the area outside the frame, leaving the source visible underneath.
    Canvas {
        id: shade

        property rect hole: Qt.rect(outline.x, outline.y, outline.width, outline.height)
        property color tint: Qt.alpha(Theme.opaqueBg, Constants.secondaryTextOpacity)

        anchors.fill: parent
        onHoleChanged: requestPaint()
        onTintChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = tint;
            ctx.fillRect(0, 0, width, height);
            ctx.save();
            ctx.beginPath();
            if (root.circular)
                ctx.arc(hole.x + hole.width / 2, hole.y + hole.height / 2, hole.width / 2, 0, Math.PI * 2);
            else
                ctx.rect(hole.x, hole.y, hole.width, hole.height);
            ctx.clip();
            ctx.clearRect(0, 0, width, height);
            ctx.restore();
        }
    }

    Rectangle {
        id: outline

        width: Math.min(root.availableWidth, root.availableHeight * root.aspectRatio)
        height: width / root.aspectRatio
        x: root.inset + (root.availableWidth - width) * root.positionX
        y: root.inset + (root.availableHeight - height) * root.positionY
        radius: root.circular ? width / 2 : Constants.size2Xs
        color: Qt.alpha(Theme.bg, 0)
        border.width: Constants.size3Xs
        border.color: Theme.accent

        Behavior on x {
            enabled: root.animate

            NumberAnimation {
                duration: Constants.animNormal
                easing.type: Easing.OutCubic
            }

        }

        Behavior on y {
            enabled: root.animate

            NumberAnimation {
                duration: Constants.animNormal
                easing.type: Easing.OutCubic
            }

        }

    }

}
