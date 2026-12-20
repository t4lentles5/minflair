import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

AppHeader {
    id: headerRoot

    required property var managerRoot

    title: {
        if (managerRoot.actionMode === "install")
            return managerRoot.selectedCategory === "featured" ? "Discover Packages" : (managerRoot.selectedCategory.charAt(0).toUpperCase() + managerRoot.selectedCategory.slice(1));

        if (managerRoot.actionMode === "remove")
            return "Installed Packages";

        return "System Updates";
    }
    icon: managerRoot.actionMode === "install" ? "rocket" : managerRoot.actionMode === "remove" ? "box" : "update"
    statusText: {
        if (managerRoot.isSearching)
            return "Searching packages...";

        if (managerRoot.actionMode === "update")
            return managerRoot.allResults.length > 0 ? (managerRoot.allResults.length + " updates available · Select AUR packages to include") : "All packages up to date";

        if (managerRoot.searchText.length > 0)
            return managerRoot.resultsModel.count + " packages found";

        if (managerRoot.actionMode === "remove")
            return managerRoot.resultsModel.count + " packages installed";

        return "";
    }
}
