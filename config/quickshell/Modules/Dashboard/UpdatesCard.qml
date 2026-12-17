import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components
import qs.Core.Services

Card {
    id: root

    readonly property string pacmanUpdates: UpdateService.pacmanUpdatesCount
    readonly property string aurUpdates: UpdateService.aurUpdatesCount
    property bool hasUpdates: (parseInt(pacmanUpdates) > 0 || parseInt(aurUpdates) > 0)
    readonly property bool isChecking: UpdateService.isCheckingUpdates
    readonly property bool isUpdating: UpdateService.isSystemUpdating

    function runUpdate() {
        SettingsService.packageManagerMode = "update";
        AppState.openWidget("packagemanager");
    }

    backgroundColor: Theme.bgTertiary
    cardRadius: Constants.panelCardRadius
    contentPadding: Constants.panelCardPadding
    implicitHeight: contentCol.implicitHeight + root.contentPadding * 2

    RowLayout {
        id: contentCol

        anchors.fill: parent
        spacing: Constants.sizeMd

        RowLayout {
            spacing: Constants.sizeSm
            Layout.fillWidth: true

            SvgIcon {
                id: statusIcon

                icon: {
                    if (root.isUpdating || root.isChecking)
                        return "reload";

                    return root.hasUpdates ? "update" : "check";
                }
                flat: true
                iconColor: root.hasUpdates ? Theme.accent : Qt.alpha(Theme.fg, 0.7)

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: Constants.animExpressive * 2
                    loops: Animation.Infinite
                    running: (root.isUpdating || root.isChecking) && Constants.durationFactor > 0
                    onRunningChanged: {
                        if (!running)
                            statusIcon.rotation = 0;

                    }
                }

            }

            ColumnLayout {
                spacing: Constants.size3Xs
                Layout.fillWidth: true

                ThemedText {
                    text: {
                        if (root.isUpdating)
                            return "Updating system...";

                        if (root.isChecking)
                            return "Checking updates...";

                        if (root.pacmanUpdates === "..." || root.aurUpdates === "...")
                            return "Checking updates...";

                        let total = (parseInt(root.pacmanUpdates) || 0) + (parseInt(root.aurUpdates) || 0);
                        return total === 1 ? "1 package pending" : (total > 0 ? total + " packages pending" : "System up to date");
                    }
                    font.bold: true
                    color: Theme.fg
                }

                ThemedText {
                    visible: root.hasUpdates || root.isChecking || root.isUpdating
                    text: {
                        if (root.isUpdating || root.isChecking || root.pacmanUpdates === "...")
                            return "Please wait";

                        let total = (parseInt(root.pacmanUpdates) || 0) + (parseInt(root.aurUpdates) || 0);
                        if (total > 0)
                            return "Pacman: " + root.pacmanUpdates + " · AUR: " + root.aurUpdates;

                        return "All packages are currently up to date";
                    }
                    customSize: Constants.sizeSm - 1
                    color: Qt.alpha(Theme.fg, 0.68)
                }

            }

        }

        Item {
            Layout.fillWidth: true
        }

        ThemedButton {
            textColor: root.hasUpdates ? Theme.accent : Theme.fg
            color: mouseArea.containsMouse ? Theme.bgSecondary : Qt.alpha(Theme.bg, 0)
            border.width: root.hasUpdates ? 1 : 0
            text: root.hasUpdates && !root.isUpdating ? "Update" : "Check"
            onClicked: {
                if (root.hasUpdates && !root.isUpdating)
                    root.runUpdate();
                else
                    UpdateService.checkUpdates();
            }
        }

    }

}
