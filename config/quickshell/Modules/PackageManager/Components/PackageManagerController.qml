import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core.Services

Item {
    id: coordinator

    required property var managerRoot
    property string installingPkg: ""
    property string actionMode: "install"
    property string selectedCategory: "featured"
    property var currentDetailPkg: null
    property string currentDetailText: ""
    readonly property alias search: searchController
    readonly property alias selection: packageSelection
    readonly property alias navigation: packageNavigation
    property alias searchText: searchController.searchText
    property alias allResults: searchController.allResults
    property alias currentSearchQuery: searchController.currentSearchQuery
    property alias isSearching: searchController.isSearching
    readonly property alias resultsModel: searchController.resultsModel
    readonly property alias selectedPackages: packageSelection.selectedPackages

    function showPackageDetails(pkgName, installed) {
        coordinator.currentDetailPkg = {
            "name": pkgName,
            "installed": !!installed
        };
        coordinator.currentDetailText = "Loading details...";
        if (managerRoot.detailsOverlayRef)
            managerRoot.detailsOverlayRef.visible = true;

        detailsProc.command = installed ? ["env", "LANG=C", SettingsService.aurHelper, "-Qi", pkgName] : ["env", "LANG=C", SettingsService.aurHelper, "-Si", pkgName];
        detailsProc.running = false;
        detailsProc.running = true;
    }

    function executeBatch() {
        if (managerRoot.installSession.running || !packageSelection.canExecuteSelection)
            return ;

        const action = packageSelection.selectionAction;
        if (action === "mixed")
            return ;

        managerRoot.installSession.start(action, coordinator.selectedPackages);
        packageSelection.clear();
        searchController.updateModel();
    }

    function installPackage(name) {
        const pkg = coordinator.allResults.find((result) => {
            return result.name === name;
        }) || coordinator.currentDetailPkg;
        if (pkg && pkg.name === name && pkg.installed) {
            removePackage(name);
            return ;
        }
        if (managerRoot.installSession.running)
            return ;

        coordinator.installingPkg = name;
        managerRoot.installSession.start("install", [name]);
    }

    function removePackage(name) {
        if (managerRoot.installSession.running)
            return ;

        coordinator.installingPkg = name;
        managerRoot.installSession.start("remove", [name]);
    }

    PackageSearchController {
        id: searchController

        managerRoot: coordinator.managerRoot
        actionMode: coordinator.actionMode
        selectedCategory: coordinator.selectedCategory
        selectedPackages: packageSelection.selectedPackages
        onUpdatesLoaded: packageSelection.selectUpdates()
    }

    PackageSelection {
        id: packageSelection

        actionMode: coordinator.actionMode
        allResults: searchController.allResults
        resultsModel: searchController.resultsModel
    }

    PackageNavigation {
        id: packageNavigation

        controller: coordinator
    }

    Process {
        id: detailsProc

        onExited: (code) => {
            if (code !== 0 && coordinator.currentDetailText === "Loading details...")
                coordinator.currentDetailText = "Could not load package details.";

        }

        stdout: SplitParser {
            onRead: (data) => {
                if (coordinator.currentDetailText === "Loading details...")
                    coordinator.currentDetailText = "";

                coordinator.currentDetailText += data + "\n";
            }
        }

    }

}
