import QtQuick

QtObject {
    id: navigation

    required property var controller
    readonly property var managerRoot: controller.managerRoot
    readonly property var resultsModel: controller.resultsModel
    readonly property var modes: ["install", "remove", "update"]
    readonly property var categoryList: ["featured", "internet", "development", "multimedia", "gaming", "utilities", "office"]

    function focusSearch() {
        if (managerRoot.searchFieldRef && managerRoot.searchFieldRef.textField) {
            managerRoot.searchFieldRef.textField.forceActiveFocus();
            managerRoot.searchFieldRef.textField.selectAll();
        }
    }

    function getNavIndex(mode, cat) {
        if (mode === "remove")
            return categoryList.length;

        if (mode === "update")
            return categoryList.length + 1;

        let idx = categoryList.indexOf(cat);
        return idx !== -1 ? idx : 0;
    }

    function cycleMode(backwards) {
        const index = Math.max(0, modes.indexOf(controller.actionMode));
        switchMode(modes[(index + (backwards ? -1 : 1) + modes.length) % modes.length]);
    }

    function switchMode(mode) {
        if (mode !== controller.actionMode)
            navigateTo(mode, controller.selectedCategory, true);

    }

    function switchCategory(category) {
        if (category !== controller.selectedCategory || controller.actionMode !== "install")
            navigateTo("install", category, false);

    }

    function navigateTo(mode, category, resetSelection) {
        const previous = getNavIndex(controller.actionMode, controller.selectedCategory);
        const direction = getNavIndex(mode, category) > previous ? 1 : -1;
        if (resetSelection) {
            controller.search.stopSearchTimers();
            controller.currentSearchQuery = "";
        }
        const applyChange = function applyChange() {
            controller.selectedCategory = category;
            controller.actionMode = mode;
            if (resetSelection)
                controller.selection.clear();

            controller.search.reset();
            if (resetSelection)
                managerRoot.triggerDelayedFocus();

        };
        if (managerRoot.pageTransitionRef)
            managerRoot.pageTransitionRef.triggerTransition(direction, applyChange);
        else
            applyChange();
    }

    function handleKeyPress(event, fromSearch) {
        let listV = managerRoot.contentCompRef ? managerRoot.contentCompRef.getListView() : null;
        if (!listV)
            return ;

        let cols = listV.cols || 1;
        if (event.key === Qt.Key_Down) {
            if (fromSearch) {
                if (listV.count > 0) {
                    listV.forceActiveFocus();
                    listV.currentIndex = 0;
                    event.accepted = true;
                }
            } else {
                if (listV.currentIndex + cols < listV.count) {
                    listV.currentIndex += cols;
                    event.accepted = true;
                }
            }
        } else if (event.key === Qt.Key_Up) {
            if (!fromSearch) {
                if (listV.currentIndex - cols >= 0) {
                    listV.currentIndex -= cols;
                    event.accepted = true;
                } else {
                    focusSearch();
                    event.accepted = true;
                }
            }
        } else if (event.key === Qt.Key_Right) {
            if (fromSearch)
                return ;

            if (listV.count > 0 && listV.currentIndex < listV.count - 1) {
                listV.currentIndex++;
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_Left) {
            if (fromSearch)
                return ;

            if (listV.currentIndex > 0) {
                listV.currentIndex--;
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_Escape) {
            if (!fromSearch) {
                focusSearch();
                event.accepted = true;
                return ;
            }
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (fromSearch && (controller.search.isDebounceTimerRunning() || (controller.actionMode === "install" && controller.searchText.length >= 2 && controller.currentSearchQuery !== controller.searchText))) {
                controller.search.applySearch();
                event.accepted = true;
                return ;
            }
            let idx = listV.currentIndex >= 0 ? listV.currentIndex : 0;
            if (controller.actionMode !== "update" && controller.selectedPackages.length === 0 && resultsModel.count > idx) {
                let pkg = resultsModel.get(idx);
                controller.selection.toggleSelect(pkg.name);
            }
            controller.executeBatch();
            event.accepted = true;
        } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            if (event.modifiers & Qt.ControlModifier) {
                cycleMode(event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier));
            } else {
                let idx = listV.currentIndex >= 0 ? listV.currentIndex : 0;
                if (resultsModel.count > idx) {
                    let pkg = resultsModel.get(idx);
                    controller.selection.toggleSelect(pkg.name);
                }
            }
            event.accepted = true;
        } else if (event.key === Qt.Key_I && (event.modifiers & Qt.ControlModifier)) {
            let idx = listV.currentIndex >= 0 ? listV.currentIndex : 0;
            if (resultsModel.count > idx) {
                let pkg = resultsModel.get(idx);
                controller.showPackageDetails(pkg.name, pkg.installed);
            }
            event.accepted = true;
        } else if (event.key === Qt.Key_R && (event.modifiers & Qt.ControlModifier)) {
            switchMode("remove");
            event.accepted = true;
        } else if (event.key === Qt.Key_U && (event.modifiers & Qt.ControlModifier)) {
            switchMode("update");
            event.accepted = true;
        } else if (event.key === Qt.Key_Space) {
            if (!fromSearch) {
                let idx = listV.currentIndex >= 0 ? listV.currentIndex : 0;
                if (resultsModel.count > idx) {
                    let pkg = resultsModel.get(idx);
                    controller.selection.toggleSelect(pkg.name);
                }
                event.accepted = true;
            }
        }
    }

}
