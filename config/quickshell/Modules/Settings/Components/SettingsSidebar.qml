pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

AppSidebar {
    id: sidebar

    required property int activeTab
    required property var tabs
    required property var order
    readonly property int aboutTab: 7
    readonly property string query: searchBox.text.trim().toLowerCase()
    readonly property var results: order.filter(tabId => {
        if (!query)
            return tabId !== aboutTab;

        const tab = tabs[tabId];
        const keywords = [tab.title, tab.category, tab.subtitle].join(" ").toLowerCase();
        return query.split(/\s+/).every(word => keywords.includes(word));
    })
    readonly property alias searchField: searchBox

    signal tabClicked(int index)

    function selectTab(tabId) {
        searchBox.text = "";
        sidebar.forceActiveFocus();
        sidebar.tabClicked(tabId);
    }

    showFooter: sidebar.query.length === 0

    search: AppSearchBar {
        id: searchBox

        placeholderText: "Search settings (/)"
        Keys.onEscapePressed: {
            text = "";
            sidebar.forceActiveFocus();
        }
        onAccepted: {
            if (sidebar.results.length)
                sidebar.selectTab(sidebar.results[0]);
        }
        onTextChanged: sidebar.scrollToTop()
    }

    ThemedText {
        visible: sidebar.results.length === 0
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: "No sections found"
        color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
    }

    Repeater {
        model: sidebar.results

        ColumnLayout {
            id: entry

            required property int index
            required property int modelData
            readonly property var tab: sidebar.tabs[modelData]

            Layout.fillWidth: true
            spacing: 0

            SidebarSectionLabel {
                visible: entry.index === 0 || sidebar.tabs[sidebar.results[entry.index - 1]]?.category !== entry.tab.category
                sectionTopMargin: entry.index === 0 ? 0 : Constants.sizeXl
                text: entry.tab.category
            }

            SidebarNavItem {
                iconName: entry.tab.icon
                labelText: entry.tab.title
                isActive: sidebar.activeTab === entry.modelData
                onRowClicked: sidebar.selectTab(entry.modelData)
            }
        }
    }


    footer: SidebarNavItem {
        iconName: sidebar.tabs[sidebar.aboutTab].icon
        labelText: sidebar.tabs[sidebar.aboutTab].title
        isActive: sidebar.activeTab === sidebar.aboutTab
        onRowClicked: sidebar.selectTab(sidebar.aboutTab)
    }
}
