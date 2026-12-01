import QtQuick
import Quickshell
import qs.Core.Services

Loader {
    id: root

    required property var panel

    signal cleared()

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

}
