import QtQuick
import qs.Core.Services

Loader {
    id: root

    required property var panel

    signal cleared()

    active: CompositorService.isHyprland
    source: "../../../Core/Services/Compositors/HyprlandPanelFocusGrab.qml"

    Binding {
        target: root.item
        property: "windows"
        value: [root.panel]
        when: root.item !== null
    }

    Binding {
        target: root.item
        property: "active"
        value: root.panel.focusable
        when: root.item !== null
    }

    Connections {
        function onCleared() {
            root.cleared();
        }

        target: root.item
    }

}
