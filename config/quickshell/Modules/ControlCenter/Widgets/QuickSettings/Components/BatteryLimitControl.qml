import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Components
import qs.Core.Services

QuickSettingsTile {
    id: root

    property bool isLimitActive: false
    property bool isVisible: true
    property bool disabled: false
    // Root-owned copy installed by Minflair, and the only path the
    // passwordless sudoers rule allows.
    readonly property string helper: "/usr/local/bin/minflair-battery-limit"

    available: SystemInfoService.hasBattery && !disabled
    isActive: root.available && root.isLimitActive
    icon: isActive ? "charger-filled" : "charger"
    label: "Charge Limit"
    subtitle: {
        if (!SystemInfoService.hasBattery)
            return "No battery";

        if (root.disabled)
            return "Unsupported";

        if (toggleProcess.running)
            return "Applying…";

        return root.isActive ? "On" : "Off";
    }
    onClicked: {
        if (root.available && !toggleProcess.running)
            toggleProcess.running = true;

    }

    Timer {
        id: updateTimer

        interval: 5000
        running: root.isVisible && root.visible && SystemInfoService.hasBattery
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            statusProcess.running = true;
        }
    }

    Process {
        id: statusProcess

        command: [Quickshell.shellDir + "/Scripts/system/toggle_battery_limit.sh", "status"]

        stdout: SplitParser {
            onRead: (data) => {
                if (!data)
                    return ;

                let val = data.trim();
                root.visible = true;
                if (val === "1") {
                    root.isLimitActive = true;
                    root.disabled = false;
                } else if (val === "0") {
                    root.isLimitActive = false;
                    root.disabled = false;
                } else if (val === "unsupported") {
                    root.disabled = true;
                    root.isLimitActive = false;
                }
            }
        }

    }

    Process {
        id: toggleProcess

        command: ["sudo", root.helper, "toggle"]
        onRunningChanged: {
            if (!running && updateTimer.running)
                statusProcess.running = true;

        }

        stdout: SplitParser {
            onRead: (data) => {
                if (data && data.trim() === "1")
                    root.isLimitActive = true;
                else if (data && data.trim() === "0")
                    root.isLimitActive = false;
            }
        }

    }

}
