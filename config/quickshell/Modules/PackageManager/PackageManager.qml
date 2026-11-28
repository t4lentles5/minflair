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
    readonly property bool inForeground: isOpen && !minimized && installConsole.Window.window !== null && installConsole.Window.window.active
    property alias searchText: controller.searchText
    property alias allResults: controller.allResults
    property alias installingPkg: controller.installingPkg
    readonly property alias canExecuteSelection: controller.canExecuteSelection
    readonly property alias selectionAction: controller.selectionAction
    property alias actionMode: controller.actionMode
    property alias selectedPackages: controller.selectedPackages
    property alias selectedPackageObjects: controller.selectedPackageObjects
    property alias currentDetailPkg: controller.currentDetailPkg
    property alias currentDetailText: controller.currentDetailText
    property alias resultsModel: controller.resultsModel
    property alias selectedCategory: controller.selectedCategory
    property alias currentSearchQuery: controller.currentSearchQuery
    property alias isSearching: controller.isSearching
    property alias searchFieldRef: pkgHeader.searchField
    readonly property alias searchField: pkgHeader.searchField
    readonly property var categoryList: controller.categoryList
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
        controller.stopSearchTimers();
    }

    function showPackageDetails(pkgName, installed) {
        controller.showPackageDetails(pkgName, installed);
        detailsOverlay.visible = true;
    }

    function restartDebounceTimer() {
        controller.restartDebounceTimer();
    }

    function isDebounceTimerRunning() {
        return controller.isDebounceTimerRunning();
    }

    function startFocusTimer() {
        focusTimer.start();
    }

    function focusSearch() {
        controller.focusSearch();
    }

    function switchMode(val) {
        controller.switchMode(val);
    }

    function switchCategory(cat) {
        controller.switchCategory(cat);
    }

    function doSearch(query) {
        controller.doSearch(query);
    }

    function updateModel() {
        controller.updateModel();
    }

    function toggleSelect(pkgName) {
        controller.toggleSelect(pkgName);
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
        controller.handleKeyPress(event, fromSearch);
    }

    function triggerDelayedFocus() {
        startFocusTimer();
    }

    widgetId: "packagemanager"
    windowTitle: "Minflair Package Manager"
    contentPadding: 0
    onIsOpenChanged: {
        if (isOpen) {
            controller.stopSearchTimers();
            controller.isSearching = false;
            controller.currentSearchQuery = "";
            if (pkgHeader.searchField)
                pkgHeader.searchField.textField.text = "";

            controller.allResults = [];
            controller.installingPkg = "";
            controller.actionMode = SettingsService.packageManagerMode || "install";
            controller.selectedPackages = [];
            controller.selectedPackageObjects = ({
            });
            controller.doSearch("");
        } else {
            controller.stopSearchTimers();
            controller.isSearching = false;
            SettingsService.packageManagerMode = "install";
        }
    }
    Component.onCompleted: {
        if (isOpen)
            controller.doSearch("");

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
            controller.doSearch(controller.searchText);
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
        sequence: "/"
        onActivated: {
            if (!searchField.textField.activeFocus && !detailsOverlay.visible)
                root.focusSearch();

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
        onActivated: {
            let modes = ["install", "remove", "update"];
            let idx = modes.indexOf(root.actionMode);
            if (idx === -1)
                idx = 0;

            root.switchMode(modes[(idx + 1) % modes.length]);
        }
    }

    Shortcut {
        enabled: !installConsole.visible
        sequence: "Ctrl+Shift+Tab"
        onActivated: {
            let modes = ["install", "remove", "update"];
            let idx = modes.indexOf(root.actionMode);
            if (idx === -1)
                idx = 0;

            root.switchMode(modes[(idx - 1 + modes.length) % modes.length]);
        }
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
                    contentComp: contentComp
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
