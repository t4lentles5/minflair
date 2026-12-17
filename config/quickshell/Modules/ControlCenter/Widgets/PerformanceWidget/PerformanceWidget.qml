import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Card {
    id: root

    property var profilesList: {
        let m = ["power-saver", "balanced"];
        if (SystemInfoService.hasPerformanceProfile)
            m.push("performance");

        return m;
    }

    cardRadius: Constants.sizeSm
    useBorder: true
    backgroundColor: Theme.bgTertiary
    contentPadding: Constants.sizeSm
    implicitHeight: profileSelect.implicitHeight + 2 * contentPadding

    ThemedSelect {
        id: profileSelect

        anchors.fill: parent
        label: "Power Profile"
        description: {
            switch (SystemInfoService.powerProfile) {
            case "power-saver":
                return "Reduces power usage";
            case "balanced":
                return "Balances speed and efficiency";
            case "performance":
                return "Prioritizes speed";
            default:
                return "";
            }
        }
        comboWidth: Constants.powerProfileWidth
        model: root.profilesList
        Component.onCompleted: {
            for (let i = 0; i < root.profilesList.length; i++) {
                if (root.profilesList[i] === SystemInfoService.powerProfile) {
                    profileSelect.currentIndex = i;
                    return ;
                }
            }
            profileSelect.currentIndex = 0;
        }
        onActivated: (index) => {
            SystemInfoService.applyProfile(root.profilesList[index]);
        }

        Connections {
            function onPowerProfileChanged() {
                for (let i = 0; i < root.profilesList.length; i++) {
                    if (root.profilesList[i] === SystemInfoService.powerProfile) {
                        profileSelect.currentIndex = i;
                        return ;
                    }
                }
                profileSelect.currentIndex = 0;
            }

            target: SystemInfoService
        }

    }

}
