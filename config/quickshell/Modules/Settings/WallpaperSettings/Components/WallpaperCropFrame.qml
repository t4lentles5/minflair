import QtQuick
import qs.Core
import qs.Core.Components
import qs.Core.Services

ImageCropFrame {
    id: root

    required property var previewRoot
    readonly property string gravity: HyprlandService.wpCropGravity

    anchors.fill: parent
    visible: previewRoot.isCropMode && (previewRoot.isWider || previewRoot.isTaller)
    aspectRatio: previewRoot.screenRatio
    positionX: gravity.includes("left") ? 0 : gravity.includes("right") ? 1 : 0.5
    positionY: gravity.includes("top") ? 0 : gravity.includes("bottom") ? 1 : 0.5
    animate: CompositorService.shellAnimationsEnabled

    Rectangle {
        x: root.frame.x + Constants.sizeXs
        y: root.frame.y + Constants.sizeXs
        implicitHeight: frameTagText.implicitHeight + Constants.sizeXs
        implicitWidth: frameTagText.implicitWidth + Constants.sizeSm
        radius: Constants.size2Xs
        color: Theme.accent

        ThemedText {
            id: frameTagText

            anchors.centerIn: parent
            text: "Display (" + root.previewRoot.getScreenRatioString() + ")"
            customSize: Constants.sizeXs
            font.bold: true
            color: Theme.bg
        }

    }

}
