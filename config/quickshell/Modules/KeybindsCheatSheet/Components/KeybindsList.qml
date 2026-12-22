import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Components

ColumnLayout {
    // searchField moved to parent
    // ThemedSearchBar moved to parent

    id: rightFlick

    property bool searching: false
    property var currentBinds: []
    property var groupedBinds: {
        let groups = [];
        let currentGroup = null;
        for (let i = 0; i < currentBinds.length; i++) {
            let item = currentBinds[i];
            if (item.is_subheader) {
                if (currentGroup !== null && currentGroup.binds.length > 0)
                    groups.push(currentGroup);

                currentGroup = {
                    "name": item.name,
                    "binds": []
                };
            } else {
                if (currentGroup === null)
                    currentGroup = {
                    "name": "General",
                    "binds": []
                };

                currentGroup.binds.push(item);
            }
        }
        if (currentGroup !== null && currentGroup.binds.length > 0)
            groups.push(currentGroup);

        return groups;
    }

    signal searchRequested(string text)

    function focusSearch() {
    }

    spacing: 0

    AppContainer {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentPadding: 0

        Repeater {
            model: rightFlick.groupedBinds

            AppGroup {
                title: modelData.name || "General"
                icon: "keyboard"
                badge: (modelData.binds ? modelData.binds.length : 0) + " binds"

                Repeater {
                    model: modelData.binds

                    KeybindItem {
                        Layout.fillWidth: true
                        uiElements: modelData.uiElements || []
                        desc: modelData.desc || ""
                    }

                }

            }

        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 300
            visible: currentBinds.length === 0

            GhostEmptyState {
                anchors.centerIn: parent
                width: parent.width
                icon: rightFlick.searching ? "search" : "keyboard"
                text: rightFlick.searching ? "No matching shortcuts" : "No shortcuts loaded"
                description: rightFlick.searching ? "Try another search or clear the filter." : "Check your compositor’s key bindings."
                isAnimating: currentBinds.length === 0
            }

        }

    }

}
