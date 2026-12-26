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

    useBorder: true
    backgroundColor: Theme.bgTertiary
    cardRadius: Constants.panelCardRadius
    contentPadding: Constants.panelCardPadding
    implicitHeight: Math.max(profileInfo.implicitHeight, profileSelect.implicitHeight) + 2 * contentPadding

    ColumnLayout {
        id: profileInfo

        anchors.left: parent.left
        anchors.right: profileSelect.left
        anchors.rightMargin: Constants.sizeXs
        anchors.verticalCenter: parent.verticalCenter
        spacing: Constants.size3Xs

        ThemedText {
            text: "Power Profile"
            font.weight: Font.Medium
        }

        RowLayout {
            visible: SystemInfoService.hasBattery
            spacing: Constants.size2Xs

            ThemedText {
                text: "Battery"
                customSize: Constants.captionSize
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
            }

            ThemedText {
                text: SystemInfoService.batteryPercentage
                customSize: Constants.captionSize
                font.weight: Font.DemiBold
                color: Qt.tint(Theme.fg, Qt.alpha(Theme.accentComplementary, Constants.secondaryTextOpacity))
            }

        }

    }

    ThemedSelect {
        id: profileSelect

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: comboWidth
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
