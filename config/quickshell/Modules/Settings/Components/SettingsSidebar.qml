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

    Component.onCompleted: moveIndicator(false)
    onActiveTabChanged: moveIndicator(true)
    onResultsChanged: Qt.callLater(moveIndicator, false)

    function moveIndicator(animate: bool) {
        if (!entries || !indicator)
            return;

        const index = results.indexOf(activeTab);
        const row = showFooter && activeTab === aboutTab ? aboutRow : entries.itemAt(index)?.navRow ?? null;
        if (indicator.parent === row)
            return;

        // Keep the current visual position when switching rows mid-animation.
        const slide = animate && row && indicator.parent && indicator.visible && Constants.animNormal > 0;
        const startY = slide ? indicator.mapToItem(row, 0, 0).y : 0;
        motion.stop();
        indicator.parent = row;
        offset.y = 0;
        if (slide) {
            motion.from = startY - indicator.y;
            motion.start();
        }
    }

    Rectangle {
        id: indicator

        parent: null
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        x: Constants.size2Xs
        width: Constants.size2Xs
        height: Constants.sizeXl
        radius: width / 2
        color: Theme.accent
        transform: Translate {
            id: offset

            NumberAnimation on y {
                id: motion

                running: false
                to: 0
                duration: Constants.animNormal
                easing.type: Easing.OutCubic
            }
        }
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

    GhostEmptyState {
        visible: sidebar.results.length === 0
        Layout.fillWidth: true
        Layout.topMargin: Constants.sizeLg
        compact: true
        icon: "search"
        text: "No sections found"
        description: "Press Esc to clear the search."
    }

    Repeater {
        id: entries

        model: sidebar.results

        ColumnLayout {
            id: entry

            required property int index
            required property int modelData
            readonly property alias navRow: navItem
            readonly property var tab: sidebar.tabs[modelData]

            Layout.fillWidth: true
            spacing: 0

            SidebarSectionLabel {
                visible: entry.index === 0 || sidebar.tabs[sidebar.results[entry.index - 1]]?.category !== entry.tab.category
                sectionTopMargin: entry.index === 0 ? 0 : Constants.sizeXl
                text: entry.tab.category
            }

            SidebarNavItem {
                id: navItem

                iconName: entry.tab.icon
                labelText: entry.tab.title
                isActive: sidebar.activeTab === entry.modelData
                onRowClicked: sidebar.selectTab(entry.modelData)
            }
        }
    }


    footer: SidebarNavItem {
        id: aboutRow

        iconName: sidebar.tabs[sidebar.aboutTab].icon
        labelText: sidebar.tabs[sidebar.aboutTab].title
        isActive: sidebar.activeTab === sidebar.aboutTab
        onRowClicked: sidebar.selectTab(sidebar.aboutTab)
    }
}
