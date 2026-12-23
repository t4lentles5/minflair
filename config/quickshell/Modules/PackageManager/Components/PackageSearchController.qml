import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: search

    required property var managerRoot
    required property string actionMode
    required property string selectedCategory
    required property var selectedPackages
    property string searchText: ""
    property var allResults: []
    property string accumulatedSearchOutput: ""
    property string currentSearchQuery: ""
    property bool isSearching: false
    readonly property alias resultsModel: resultsModel

    signal updatesLoaded()

    function stopSearchTimers() {
        debounceTimer.stop();
        startSearchTimer.stop();
        if (searchProc.running)
            searchProc.running = false;

        search.isSearching = false;
    }

    function restartDebounceTimer() {
        debounceTimer.restart();
    }

    function isDebounceTimerRunning() {
        return debounceTimer.running;
    }

    function applySearch() {
        debounceTimer.stop();
        if (actionMode === "install")
            doSearch(searchText);
        else
            updateModel();
    }

    function reset() {
        allResults = [];
        resultsModel.clear();
        if (managerRoot.searchFieldRef)
            managerRoot.searchFieldRef.textField.text = "";

        searchText = "";
        debounceTimer.stop();
        doSearch("");
    }

    function doSearch(query) {
        startSearchTimer.stop();
        searchProc.running = false;
        startSearchTimer.targetQuery = "";
        if (actionMode === "remove") {
            startSearchTimer.nextCommand = ["--list-installed"];
        } else if (actionMode === "update") {
            startSearchTimer.nextCommand = ["--list-updates"];
        } else if (query.length === 0) {
            startSearchTimer.nextCommand = ["--featured", selectedCategory];
        } else if (query.length < 2) {
            currentSearchQuery = "";
            allResults = [];
            updateModel();
            isSearching = false;
            return ;
        } else {
            startSearchTimer.targetQuery = query;
            startSearchTimer.nextCommand = [query];
        }
        startSearchTimer.restart();
    }

    function updateModel() {
        let currentPkgName = "";
        let listV = managerRoot.contentCompRef ? managerRoot.contentCompRef.getListView() : null;
        if (listV && listV.currentIndex >= 0 && resultsModel.count > listV.currentIndex)
            currentPkgName = resultsModel.get(listV.currentIndex).name;

        resultsModel.clear();
        let data = search.allResults;
        if ((search.actionMode === "remove" || search.actionMode === "update") && search.searchText.length > 0) {
            let q = search.searchText.toLowerCase();
            data = data.filter(function(p) {
                return (p.name && p.name.toLowerCase().indexOf(q) !== -1) || (p.description && p.description.toLowerCase().indexOf(q) !== -1);
            });
        }
        for (let i = 0; i < data.length; i++) {
            let p = data[i];
            resultsModel.append({
                "name": p.name,
                "version": p.version || "",
                "repo": p.repo || "",
                "source": p.source || "",
                "description": p.description || "",
                "installed": !!p.installed,
                "selected": search.selectedPackages.indexOf(p.name) !== -1
            });
        }
        if (listV) {
            let restored = false;
            if (currentPkgName !== "") {
                for (let i = 0; i < resultsModel.count; i++) {
                    if (resultsModel.get(i).name === currentPkgName) {
                        listV.currentIndex = i;
                        restored = true;
                        break;
                    }
                }
            }
            if (!restored)
                listV.currentIndex = resultsModel.count > 0 ? 0 : -1;

        }
    }

    ListModel {
        id: resultsModel
    }

    Timer {
        id: startSearchTimer

        property var nextCommand: []
        property string targetQuery: ""

        interval: 10
        repeat: false
        onTriggered: {
            search.isSearching = true;
            search.accumulatedSearchOutput = "";
            search.currentSearchQuery = targetQuery;
            let baseCmd = ["python3", Quickshell.shellDir + "/Modules/PackageManager/scripts/search_packages.py"];
            searchProc.command = baseCmd.concat(nextCommand);
            searchProc.running = true;
        }
    }

    Timer {
        id: debounceTimer

        interval: 700
        repeat: false
        onTriggered: search.applySearch()
    }

    Process {
        id: searchProc

        command: ["echo", ""]
        onExited: function(exitCode) {
            if (searchProc.running || startSearchTimer.running)
                return ;

            search.isSearching = false;
            if (search.actionMode === "install" && search.searchText !== "" && search.currentSearchQuery !== search.searchText) {
                search.accumulatedSearchOutput = "";
                return ;
            }
            if (exitCode === 0) {
                try {
                    search.allResults = JSON.parse(search.accumulatedSearchOutput);
                    if (search.actionMode === "update")
                        search.updatesLoaded();

                    search.updateModel();
                } catch (e) {
                    console.error("PackageManager: Error parsing search results: " + e);
                    search.allResults = [];
                    resultsModel.clear();
                }
            }
            search.accumulatedSearchOutput = "";
            managerRoot.triggerDelayedFocus();
        }

        stdout: SplitParser {
            onRead: (data) => {
                search.accumulatedSearchOutput += data;
            }
        }

    }

}
