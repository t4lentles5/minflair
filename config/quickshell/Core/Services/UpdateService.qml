import Qt.labs.folderlistmodel
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Services
pragma Singleton

Item {
    id: updateService

    property bool packageOperationRunning: false
    readonly property bool pacmanLocked: lockFiles.count > 0
    readonly property bool isSystemUpdating: packageOperationRunning || pacmanLocked
    property bool packageManagerChecksEnabled: true
    property int packageManagerCheckInterval: 3.6e+06
    property string pacmanUpdatesCount: "..."
    property string aurUpdatesCount: "..."
    readonly property bool isCheckingUpdates: pacmanProc.running === true || aurProc.running === true

    signal checkUpdates()

    onPackageManagerChecksEnabledChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onPackageManagerCheckIntervalChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onIsSystemUpdatingChanged: {
        if (!updateService.isSystemUpdating) {
            updateService.pacmanUpdatesCount = "...";
            updateService.aurUpdatesCount = "...";
            checkDelayTimer.start();
        }
    }
    onCheckUpdates: {
        pacmanProc.running = false;
        pacmanProc.running = true;
        aurProc.running = false;
        aurProc.running = true;
    }

    Process {
        id: pacmanProc

        command: ["sh", "-c", "checkupdates | wc -l || echo 0"]

        stdout: SplitParser {
            onRead: (data) => {
                updateService.pacmanUpdatesCount = data.trim();
            }
        }

    }

    Process {
        id: aurProc

        command: ["sh", "-c", SettingsService.aurHelper + " -Qua | wc -l || echo 0"]

        stdout: SplitParser {
            onRead: (data) => {
                updateService.aurUpdatesCount = data.trim();
            }
        }

    }

    FolderListModel {
        id: lockFiles

        // Directory changes must not restart the hourly timer.
        property bool initialized: false

        onStatusChanged: {
            if (status === FolderListModel.Ready)
                initialized = true;

        }
        folder: "file:///var/lib/pacman"
        nameFilters: ["db.lck"]
        showDirs: false
    }

    Timer {
        id: hourlyUpdateTimer

        interval: updateService.packageManagerCheckInterval
        running: SettingsService.settingsLoaded && lockFiles.initialized && updateService.packageManagerChecksEnabled && !DisplayProfileService.gameModeActive
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!DisplayProfileService.gameModeActive && !updateService.isSystemUpdating && !updateService.isCheckingUpdates)
                updateService.checkUpdates();

        }
    }

    Timer {
        id: checkDelayTimer

        interval: 800
        repeat: false
        onTriggered: {
            if (!DisplayProfileService.gameModeActive && !updateService.isSystemUpdating && !updateService.isCheckingUpdates)
                updateService.checkUpdates();

        }
    }

}
