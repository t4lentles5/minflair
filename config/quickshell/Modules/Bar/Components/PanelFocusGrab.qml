import QtQuick
import QtQuick.Window
import Quickshell
import qs.Core.Services

Loader {
    id: root

    required property var panel
    required property bool needsFocus
    readonly property bool tracking: CompositorService.isNiri && needsFocus && panel.visible
    readonly property bool panelActive: !!panel.contentItem.Window.window?.active
    property bool receivedFocus: false

    signal cleared()

    onTrackingChanged: {
        receivedFocus = tracking && panelActive;
        lostFocus.stop();
    }
    onPanelActiveChanged: {
        if (!tracking)
            return;
        if (panelActive) {
            receivedFocus = true;
            lostFocus.stop();
        } else if (receivedFocus) {
            lostFocus.restart();
        }
    }

    active: CompositorService.isHyprland
    Component.onCompleted: {
        if (active)
            setSource(Quickshell.shellDir + "/Core/Services/Compositors/HyprlandPanelFocusGrab.qml", {
            "panel": root.panel
        });

    }

    Connections {
        function onCleared() {
            root.cleared();
        }

        target: root.item
    }

    Timer {
        id: lostFocus
        interval: 120
        onTriggered: {
            if (root.tracking && !root.panelActive)
                root.cleared();
        }
    }
}
