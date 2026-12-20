import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

AppSidebar {
    id: sidebarRoot

    required property var managerRoot
    readonly property alias searchField: searchField

    showSearch: managerRoot.actionMode !== "update"

    SidebarSectionLabel {
        text: "Packages"
    }

    // Mode 1: Discover
    SidebarNavItem {
        iconName: "rocket"
        labelText: "Discover"
        statusText: ""
        isActive: managerRoot.actionMode === "install"
        onRowClicked: managerRoot.switchMode("install")
    }

    // Mode 2: Installed
    SidebarNavItem {
        iconName: "box"
        labelText: "Installed"
        statusText: managerRoot.actionMode === "remove" && managerRoot.resultsModel.count > 0 ? (managerRoot.resultsModel.count + "") : ""
        isActive: managerRoot.actionMode === "remove"
        onRowClicked: managerRoot.switchMode("remove")
    }

    // Mode 3: Updates
    SidebarNavItem {
        iconName: "update"
        labelText: "Updates"
        statusText: {
            if (managerRoot.actionMode === "update" && managerRoot.allResults.length > 0)
                return managerRoot.allResults.length + "";

            return "";
        }
        isActive: managerRoot.actionMode === "update"
        onRowClicked: managerRoot.switchMode("update")
    }

    // Categories Section (Featured for Discover Mode)
    SidebarSectionLabel {
        visible: managerRoot.actionMode === "install"
        text: "Featured"
        sectionTopMargin: Constants.sizeXl
    }

    Repeater {
        model: managerRoot.actionMode === "install" ? [{
            "label": "All Featured",
            "val": "featured",
            "icon": "sparkles"
        }, {
            "label": "Internet",
            "val": "internet",
            "icon": "wifi"
        }, {
            "label": "Development",
            "val": "development",
            "icon": "code"
        }, {
            "label": "Multimedia",
            "val": "multimedia",
            "icon": "music"
        }, {
            "label": "Gaming",
            "val": "gaming",
            "icon": "gamepad"
        }, {
            "label": "Utilities",
            "val": "utilities",
            "icon": "tune"
        }, {
            "label": "Office",
            "val": "office",
            "icon": "clipboard"
        }] : []

        SidebarNavItem {
            iconName: modelData.icon
            labelText: modelData.label
            isActive: managerRoot.selectedCategory === modelData.val && managerRoot.searchText === ""
            onRowClicked: managerRoot.switchCategory(modelData.val)
        }

    }

    search: AppSearchBar {
        id: searchField

        placeholderText: managerRoot.actionMode === "remove" ? "Search installed (/)" : "Search packages (/)"
        text: managerRoot.searchText
        onSearchRequested: (text) => {
            managerRoot.searchText = text;
            managerRoot.stopSearchTimers();
            managerRoot.restartDebounceTimer();
        }
        textField.onTextChanged: {
            if (searchField.textField.text.length > 0 && !searchField.textField.activeFocus)
                searchField.textField.forceActiveFocus();

        }
        textField.Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                if (managerRoot.searchText !== "") {
                    managerRoot.searchText = "";
                    event.accepted = true;
                    return ;
                }
                if (managerRoot.contentCompRef)
                    managerRoot.contentCompRef.focusListView();
                else
                    searchField.textField.focus = false;
                event.accepted = true;
                return ;
            }
            managerRoot.handleKeyPress(event, true);
        }
    }

}
