import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

AppSidebar {
    id: sidebarRoot

    required property var keybindsRoot
    readonly property alias searchField: searchField

    SidebarSectionLabel {
        text: "Categories"
    }

    // All Keybinds (Tab)
    SidebarNavItem {
        iconName: "keyboard"
        labelText: "All Keybinds"
        statusText: keybindsRoot.totalKeybinds > 0 ? (keybindsRoot.totalKeybinds + "") : ""
        isActive: keybindsRoot.selectedCategory === "All"
        onRowClicked: keybindsRoot.selectCategory("All")
    }

    Repeater {
        model: keybindsRoot.hyprlandData

        SidebarNavItem {
            iconName: keybindsRoot.categoryIcon(modelData.section)
            labelText: modelData.section
            statusText: modelData.bindCount > 0 ? (modelData.bindCount + "") : ""
            isActive: keybindsRoot.selectedCategory === modelData.section
            onRowClicked: keybindsRoot.selectCategory(modelData.section)
        }

    }

    search: AppSearchBar {
        id: searchField

        placeholderText: "Search keybinds (/)"
        text: keybindsRoot.searchText
        onSearchRequested: (text) => {
            keybindsRoot.searchText = text;
        }
        textField.Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                if (keybindsRoot.searchText !== "") {
                    keybindsRoot.searchText = "";
                    event.accepted = true;
                }
            }
        }
    }

}
