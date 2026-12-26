import QtQuick

QtObject {
    required property string actionMode
    required property var allResults
    required property var resultsModel
    property var selectedPackages: []
    property var selectedPackageObjects: ({
    })
    readonly property bool canExecuteSelection: selectedPackages.length > 0 || (actionMode === "update" && allResults.some((pkg) => {
        return pkg.source !== "AUR";
    }))
    readonly property string selectionAction: {
        if (actionMode !== "install" || selectedPackages.length === 0)
            return actionMode;

        let installed = 0;
        for (const name of selectedPackages) {
            const pkg = allResults.find((result) => {
                return result.name === name;
            }) || selectedPackageObjects[name];
            if (pkg && pkg.installed)
                installed++;

        }
        if (installed === selectedPackages.length)
            return "remove";

        return installed > 0 ? "mixed" : "install";
    }

    function clear() {
        selectedPackages = [];
        selectedPackageObjects = ({
        });
    }

    function snapshot(pkg) {
        return {
            "name": pkg.name,
            "version": pkg.version,
            "repo": pkg.repo,
            "source": pkg.source,
            "description": pkg.description,
            "installed": pkg.installed
        };
    }

    function selectUpdates() {
        const names = [];
        const packages = {
        };
        for (const pkg of allResults) {
            if (pkg.source === "AUR") {
                names.push(pkg.name);
                packages[pkg.name] = snapshot(pkg);
            }
        }
        selectedPackages = names;
        selectedPackageObjects = packages;
    }

    function toggleSelect(pkgName) {
        if (actionMode === "update" && !allResults.some((pkg) => {
            return pkg.name === pkgName && pkg.source === "AUR";
        }))
            return ;

        let row = -1;
        for (let i = 0; i < resultsModel.count; i++) {
            if (resultsModel.get(i).name === pkgName) {
                row = i;
                break;
            }
        }
        const names = selectedPackages.slice();
        const packages = Object.assign({
        }, selectedPackageObjects);
        const index = names.indexOf(pkgName);
        const adding = index === -1;
        if (adding) {
            const pkg = row >= 0 ? resultsModel.get(row) : allResults.find((result) => {
                return result.name === pkgName;
            });
            names.push(pkgName);
            if (pkg)
                packages[pkgName] = snapshot(pkg);

        } else {
            names.splice(index, 1);
            delete packages[pkgName];
        }
        selectedPackages = names;
        selectedPackageObjects = packages;
        if (row >= 0)
            resultsModel.setProperty(row, "selected", adding);

    }

}
