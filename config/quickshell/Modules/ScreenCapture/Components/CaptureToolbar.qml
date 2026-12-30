import QtQuick
import qs.Core
import qs.Core.Components
import qs.Core.Services

Row {
    id: bar

    readonly property bool squareCorners: DisplayProfileService.gameModeActive
    required property CaptureController controller
    readonly property var delays: [0, 3, 5, 10]
    readonly property bool popupVisible: timer.popupVisible
    readonly property alias timerBackground: timer.popupBackground

    function activateExtra() {
        if (controller.video)
            controller.audio = !controller.audio;
        else
            controller.execute(true);
    }

    function navigate(key) {
        if (key === Qt.Key_Left || key === Qt.Key_Right)
            controller.stepTarget(key === Qt.Key_Left ? -1 : 1);
        else if ([Qt.Key_Up, Qt.Key_Down, Qt.Key_Tab, Qt.Key_Backtab, Qt.Key_R].includes(key))
            controller.setMode(controller.video ? "capture" : "record");
        else if (key >= Qt.Key_1 && key <= Qt.Key_3)
            controller.setTarget(controller.targets[key - Qt.Key_1].value);
        else if (key === Qt.Key_T)
            timer.openPopup();
        else if ((key === Qt.Key_O && !controller.video) || (key === Qt.Key_A && controller.video))
            activateExtra();
    }

    spacing: Constants.sizeXs

    ThemedSegmented {
        radius: bar.squareCorners ? 0 : Constants.sizeSm
        iconOnly: true
        keyboardManaged: true
        model: [{
            "value": "capture",
            "label": "Screenshot (Tab)",
            "icon": "capture"
        }, {
            "value": "record",
            "label": "Record (Tab / R)",
            "icon": "movie"
        }]
        currentValue: bar.controller.mode
        onActivated: (value) => {
            return bar.controller.setMode(value);
        }
    }

    Divider {
    }

    ThemedSegmented {
        radius: bar.squareCorners ? 0 : Constants.sizeSm
        iconOnly: true
        keyboardManaged: true
        flat: true
        disabledValue: bar.controller.video ? "window" : null
        model: bar.controller.targets
        currentValue: bar.controller.target
        onActivated: (value) => {
            return bar.controller.setTarget(value);
        }
    }

    Divider {
    }

    ThemedSelect {
        id: timer

        squareCorners: bar.squareCorners
        compact: true
        inlinePopup: true
        leadingIcon: "clock"
        comboWidth: Constants.size5Xl * 2
        width: comboWidth
        height: Constants.size4Xl
        model: ["Off", "3 seconds", "5 seconds", "10 seconds"]
        textMap: ({
            "3 seconds": "3s",
            "5 seconds": "5s",
            "10 seconds": "10s"
        })
        currentIndex: bar.delays.indexOf(bar.controller.delaySeconds)
        onActivated: (index) => {
            return bar.controller.delaySeconds = bar.delays[index];
        }
        onPopupVisibleChanged: {
            if (!popupVisible && bar.visible)
                bar.parent.forceActiveFocus();

        }

        HoverHandler {
            id: timerHover
        }

        ThemedTooltip {
            squareCorners: bar.squareCorners
            visible: timerHover.hovered && !timer.popupVisible
            text: "Timer (T)"
        }

    }

    SvgIconButton {
        id: extra

        width: Constants.size4Xl
        height: width
        radius: bar.squareCorners ? 0 : Constants.sizeSm
        flat: true
        iconSize: Constants.sizeXl
        icon: bar.controller.video ? (bar.controller.audio ? "volume" : "volume-off") : "ocr"
        iconColor: bar.controller.video && bar.controller.audio ? Theme.accent : Theme.fg
        onClicked: bar.activateExtra()

        ThemedTooltip {
            squareCorners: bar.squareCorners
            visible: extra.hovered
            text: bar.controller.video ? (bar.controller.audio ? "Mute system audio (A)" : "Include system audio (A)") : "Extract text (O)"
        }

    }

    ThemedButton {
        primary: true
        height: Constants.size4Xl
        radius: bar.squareCorners ? 0 : Constants.sizeSm
        border.width: 0
        text: bar.controller.video ? "Record" : "Capture"
        textColor: Theme.opaqueBg
        onClicked: bar.controller.execute()

        ThemedTooltip {
            squareCorners: bar.squareCorners
            visible: parent.mouseArea.containsMouse
            text: bar.controller.video ? "Record (Enter)" : "Capture (Enter)"
        }

    }

    component Divider: Rectangle {
        width: Constants.hairline
        height: Constants.size2Xl
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.border
    }

}
