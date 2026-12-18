import QtQuick
import qs.Core
import qs.Core.Components
import qs.Core.Services

Row {
    id: root

    required property CaptureController controller

    spacing: Constants.sizeSm

    SvgIcon {
        anchors.verticalCenter: parent.verticalCenter
        flat: true
        icon: "record-icon"
        iconColor: Theme.accent
        iconSize: Constants.sizeXl
    }

    ThemedText {
        anchors.verticalCenter: parent.verticalCenter
        text: RecorderService.formattedTime()
    }

    ThemedButton {
        radius: DisplayProfileService.gameModeActive ? 0 : Constants.sizeLg
        height: Constants.size4Xl
        disabled: root.controller.finishing
        text: disabled ? "Finishing…" : RecorderService.pending ? "Cancel" : "Stop"
        onClicked: root.controller.execute()
    }

}
