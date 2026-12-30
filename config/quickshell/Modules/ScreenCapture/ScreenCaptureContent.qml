import "Components"
import QtQuick
import qs.Core
import qs.Core.Services

Item {
    id: root

    readonly property int outerRadius: DisplayProfileService.gameModeActive ? 0 : Constants.sizeXl
    property var widget: null
    property alias initialFocusItem: root
    readonly property bool hidden: controller.hidden
    readonly property bool counting: controller.phase === "countdown"
    readonly property bool pendingPhoto: controller.pendingPhoto
    readonly property alias controllerRef: controller
    readonly property alias timerBackground: toolbar.timerBackground

    function cancel() {
        controller.cancel();
    }

    function close() {
        controller.cancel();
        AppState.closeWidget("screenshot");
    }

    enabled: !widget || widget.isOpen
    implicitWidth: (compact.item ? compact.item.implicitWidth : toolbar.implicitWidth) + 2 * Constants.sizeXs
    implicitHeight: Constants.size4Xl + 2 * Constants.sizeXs
    focus: true
    opacity: widget ? widget.openProgress : 1
    Keys.onPressed: (event) => {
        if (toolbar.popupVisible)
            return ;

        event.accepted = true;
        if (event.isAutoRepeat && ![Qt.Key_Left, Qt.Key_Right].includes(event.key))
            return ;

        if (event.key === Qt.Key_Escape) {
            close();
        } else if (counting) {
            if (event.key === Qt.Key_Space)
                close();

        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || (controller.busy && event.key === Qt.Key_Space))
            controller.execute();
        else if (!controller.busy)
            toolbar.navigate(event.key);
    }

    CaptureController {
        id: controller

        onDismiss: root.close()
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.bg, 0)
        radius: root.outerRadius
        border.color: Theme.border
        border.width: Constants.hairline
    }

    CaptureToolbar {
        id: toolbar

        anchors.centerIn: parent
        controller: root.controllerRef
        visible: !compact.active
    }

    Loader {
        id: compact

        anchors.centerIn: parent
        active: root.counting || controller.busy
        sourceComponent: root.counting ? countdown : recording
    }

    Component {
        id: countdown

        CaptureCountdown {
            controller: root.controllerRef
        }

    }

    Component {
        id: recording

        RecordingControls {
            controller: root.controllerRef
        }

    }

}
