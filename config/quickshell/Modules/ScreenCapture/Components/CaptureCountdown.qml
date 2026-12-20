import QtQuick
import qs.Core
import qs.Core.Components
import qs.Core.Services

Row {
    id: root

    required property CaptureController controller

    spacing: Constants.sizeXs

    Item {
        width: Constants.size4Xl
        height: width

        Canvas {
            id: ring

            property real progress: 1

            anchors.fill: parent
            Component.onCompleted: {
                if (Constants.durationFactor > 0)
                    drain.start();

            }
            onProgressChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.beginPath();
                ctx.arc(width / 2, height / 2, Constants.sizeLg, -Math.PI / 2, progress * 2 * Math.PI - Math.PI / 2);
                ctx.strokeStyle = Theme.accent;
                ctx.lineWidth = Constants.size3Xs;
                ctx.stroke();
            }

            NumberAnimation {
                id: drain

                target: ring
                property: "progress"
                to: 0
                duration: root.controller.delaySeconds * 1000
            }

        }

        ThemedText {
            anchors.centerIn: parent
            text: root.controller.remaining + "s"
        }

    }

    ThemedButton {
        radius: DisplayProfileService.gameModeActive ? 0 : Constants.sizeSm
        text: "Cancel"
        height: Constants.size4Xl
        onClicked: root.controller.dismiss()
    }

}
