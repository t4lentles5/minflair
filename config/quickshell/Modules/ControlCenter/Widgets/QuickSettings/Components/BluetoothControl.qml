import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Components

QuickSettingsTile {
    id: root

    property bool expanded: false
    property bool isScanning: btDiscoveryProc.running
    property var btList: []
    property string connectionStatus: ""
    property bool isConnecting: btConnectProc.running
    property bool isVisible: true
    readonly property bool monitoring: isVisible && visible
    readonly property bool scanVisible: monitoring && expanded && isActive

    function toggle() {
        btSetProc.command = ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/bluetooth.py", "toggle-power"];
        btSetProc.running = true;
    }

    function scan() {
        if (!root.scanVisible)
            return ;

        btDiscoveryProc.running = false;
        btDiscoveryProc.running = true;
    }

    function connect(mac) {
        if (btConnectProc.running)
            return ;

        connectionStatusTimer.stop();
        btConnectProc.hasResult = false;
        connectionStatus = "Connecting…";
        btConnectProc.command = ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/bluetooth.py", "toggle-connect", mac];
        btConnectProc.running = true;
    }

    onMonitoringChanged: {
        if (!monitoring)
            btGetProc.running = false;

    }
    onScanVisibleChanged: {
        if (scanVisible)
            scan();
        else
            btDiscoveryProc.running = false;
    }
    hasMenu: true
    icon: root.isActive ? "bluetooth" : "bluetooth-off"
    label: "Bluetooth"
    subtitle: {
        if (!isActive)
            return "Off";

        for (let i = 0; i < btList.length; i++) {
            if (btList[i].connected)
                return btList[i].name;

        }
        return "Disconnected";
    }
    onClicked: root.toggle()
    onIsActiveChanged: {
        if (!isActive)
            btList = [];

    }

    EventRefresh {
        active: root.monitoring
        command: ["stdbuf", "-oL", "gdbus", "monitor", "--system", "--dest", "org.bluez"]
        pattern: /Powered|Connected|InterfacesAdded|InterfacesRemoved|Alias|NameOwnerChanged/
        fallbackInterval: 2500
        onRefresh: {
            if (!btGetProc.running)
                btGetProc.running = true;

        }
    }

    Process {
        id: btGetProc

        command: ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/bluetooth.py", "status"]

        stdout: SplitParser {
            onRead: (data) => {
                if (!data)
                    return ;

                try {
                    let parsed = JSON.parse(data);
                    root.isActive = parsed.powered;
                    if (!btDiscoveryProc.running || root.btList.length === 0) {
                        let devs = (parsed.devices || []).slice();
                        if (devs.length > 0 || !root.isScanning)
                            root.btList = devs;

                    }
                } catch (e) {
                }
            }
        }

    }

    Process {
        id: btSetProc

        onRunningChanged: {
            if (!running && root.monitoring)
                btGetProc.running = true;

        }
    }

    Process {
        id: btDiscoveryProc

        command: ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/bluetooth.py", "scan"]

        stdout: SplitParser {
            onRead: (data) => {
                if (!data)
                    return ;

                try {
                    let parsed = JSON.parse(data);
                    if (parsed.event === "devices")
                        root.btList = (parsed.devices || []).slice();

                } catch (e) {
                }
            }
        }

    }

    Process {
        id: btConnectProc

        property bool hasResult: false

        onRunningChanged: {
            if (!running && root.monitoring)
                btGetProc.running = true;

        }
        onExited: {
            if (!hasResult) {
                root.connectionStatus = "Connection failed";
                connectionStatusTimer.restart();
            }
        }

        stdout: SplitParser {
            onRead: (data) => {
                try {
                    const result = JSON.parse(data.trim());
                    btConnectProc.hasResult = true;
                    root.connectionStatus = result.success ? "Connected" : (result.output || "Connection failed");
                    connectionStatusTimer.restart();
                } catch (e) {
                }
            }
        }

    }

    Timer {
        id: connectionStatusTimer

        interval: 4000
        onTriggered: root.connectionStatus = ""
    }

}
