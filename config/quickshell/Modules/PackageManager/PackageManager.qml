import QtQml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Core.Windows
import qs.Modules.PackageManager.Components

AppWindow {
    id: root

    required property PackageInstallSession installSession
    property alias searchText: controller.searchText
    property alias allResults: controller.allResults
    property alias installingPkg: controller.installingPkg
    readonly property alias canExecuteSelection: controller.selection.canExecuteSelection
    readonly property alias selectionAction: controller.selection.selectionAction
    property alias actionMode: controller.actionMode
    property alias selectedPackages: controller.selection.selectedPackages
    property alias selectedPackageObjects: controller.selection.selectedPackageObjects
    property alias currentDetailPkg: controller.currentDetailPkg
    property alias currentDetailText: controller.currentDetailText
    property alias resultsModel: controller.resultsModel
    property alias selectedCategory: controller.selectedCategory
    property alias currentSearchQuery: controller.currentSearchQuery
    property alias isSearching: controller.isSearching
    property alias searchFieldRef: sidebar.searchField
    readonly property alias searchField: sidebar.searchField
    readonly property var categoryList: controller.navigation.categoryList
    readonly property alias detailsOverlayRef: detailsOverlay
    readonly property alias pageTransitionRef: pageTransition
    readonly property alias contentCompRef: contentComp
    readonly property alias focusTimerRef: focusTimer

    function activateWindow() {
        minimized = false;
        const window = installConsole.Window.window;
        if (window)
            window.requestActivate();

    }

    function stopSearchTimers() {
        controller.search.stopSearchTimers();
    }

    function showPackageDetails(pkgName, installed) {
        controller.showPackageDetails(pkgName, installed);
        detailsOverlay.visible = true;
    }

    function restartDebounceTimer() {
        controller.search.restartDebounceTimer();
    }

    function isDebounceTimerRunning() {
        return controller.search.isDebounceTimerRunning();
    }

    function startFocusTimer() {
        focusTimer.start();
    }

    function focusSearch() {
        controller.navigation.focusSearch();
    }

    function switchMode(val) {
        controller.navigation.switchMode(val);
    }

    function switchCategory(cat) {
        controller.navigation.switchCategory(cat);
    }

    function doSearch(query) {
        controller.search.doSearch(query);
    }

    function updateModel() {
        controller.search.updateModel();
    }

    function toggleSelect(pkgName) {
        controller.selection.toggleSelect(pkgName);
    }

    function executeBatch() {
        controller.executeBatch();
    }

    function installPackage(name) {
        controller.installPackage(name);
    }

    function removePackage(name) {
        controller.removePackage(name);
    }

    function handleKeyPress(event, fromSearch) {
        controller.navigation.handleKeyPress(event, fromSearch);
    }

    function triggerDelayedFocus() {
        startFocusTimer();
    }

    widgetId: "packagemanager"
    windowTitle: "Minflair Package Manager"
    contentPadding: 0
    searchInput: installConsole.visible || detailsOverlay.visible || actionMode === "update" ? null : sidebar.searchField.textField
    onIsOpenChanged: {
        if (isOpen) {
            controller.search.stopSearchTimers();
            controller.currentSearchQuery = "";
            controller.installingPkg = "";
            controller.actionMode = SettingsService.packageManagerMode || "install";
            controller.selection.clear();
            controller.search.reset();
        } else {
            controller.search.stopSearchTimers();
            SettingsService.packageManagerMode = "install";
        }
    }
    Component.onCompleted: {
        if (isOpen)
            controller.search.doSearch("");

    }
    onWindowReadyForFocus: {
        if (installConsole.visible)
            installConsole.focusTerminal();
        else if (contentComp)
            contentComp.focusListView();
    }

    Connections {
        function onFinished() {
            controller.installingPkg = "";
            detailsOverlay.visible = false;
            controller.search.doSearch(controller.searchText);
        }

        target: root.installSession
    }

    PackageManagerController {
        id: controller

        visible: false
        managerRoot: root
    }

    Timer {
        id: focusTimer

        interval: 50
        repeat: false
        onTriggered: {
            if (installConsole.visible)
                installConsole.focusTerminal();
            else if (contentComp)
                contentComp.focusListView();
        }
    }

    Shortcut {
        enabled: !installConsole.visible
        sequence: "Ctrl+I"
        onActivated: {
            let listV = contentComp ? contentComp.getListView() : null;
            let idx = (listV && listV.currentIndex >= 0) ? listV.currentIndex : 0;
            if (controller.resultsModel.count > idx) {
                let pkg = controller.resultsModel.get(idx);
                root.showPackageDetails(pkg.name, pkg.installed);
            }
        }
    }

    Shortcut {
        enabled: !installConsole.visible
        sequence: "Ctrl+Tab"
        onActivated: controller.navigation.cycleMode(false)
    }

    Shortcut {
        enabled: !installConsole.visible
        sequence: "Ctrl+Shift+Tab"
        onActivated: controller.navigation.cycleMode(true)
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 0

        PackageManagerSidebar {
            id: sidebar

            enabled: !installConsole.visible
            managerRoot: root
        }

        Item {
            id: mainContentContainer

            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                id: mainContentCol

                enabled: !installConsole.visible
                anchors.fill: parent
                spacing: 0

                PackageManagerHeader {
                    id: pkgHeader

                    managerRoot: root
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: Constants.sizeLg

                    PageTransitionView {
                        id: pageTransition

                        anchors.fill: parent

                        PackageManagerContent {
                            id: contentComp

                            anchors.fill: parent
                            managerRoot: root
                        }

                    }

                }

            }

            PackageDetailsOverlay {
                id: detailsOverlay

                enabled: !installConsole.visible
                anchors.fill: parent
                visible: false
                managerRoot: root
                z: 100
            }

            PackageInstallConsole {
                id: installConsole

                anchors.fill: parent
                session: root.installSession
                z: 101
                onVisibleChanged: {
                    if (!visible)
                        root.triggerDelayedFocus();

                }
            }

        }

    }

}
