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
    property bool isScanning: wifiScanProc.running
    property var wifiList: []
    property string connectedSsid: "Disconnected"
    property string connectionStatus: ""
    property string currentSsid: {
        if (!isActive)
            return "Off";

        return connectedSsid;
    }
    property bool isVisible: true
    readonly property bool monitoring: isVisible && visible
    readonly property bool scanVisible: monitoring && expanded && isActive

    function toggle() {
        wifiSetProc.command = ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/wifi.py", "toggle-radio"];
        wifiSetProc.running = true;
        root.isActive = !root.isActive;
    }

    function scan(forceRescan) {
        if (!root.scanVisible)
            return ;

        let rescan = (forceRescan === undefined) ? true : forceRescan;
        wifiScanProc.command = ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/wifi.py", "scan", rescan ? "yes" : "no"];
        wifiScanProc.running = false;
        wifiScanProc.running = true;
    }

    function connect(ssid) {
        if (wifiConnectProc.running)
            return ;

        connectionStatusTimer.stop();
        wifiConnectProc.hasResult = false;
        connectionStatus = "Connecting to " + ssid + "…";
        wifiConnectProc.command = ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/wifi.py", "connect", ssid];
        wifiConnectProc.running = true;
    }

    onMonitoringChanged: {
        if (!monitoring)
            wifiGetProc.running = false;

    }
    onScanVisibleChanged: {
        if (scanVisible)
            scan();
        else
            wifiScanProc.running = false;
    }
    hasMenu: true
    icon: root.isActive ? "wifi" : "wifi-off"
    label: "Wi-Fi"
    subtitle: root.currentSsid
    onClicked: root.toggle()
    onIsActiveChanged: {
        if (!isActive) {
            wifiList = [];
            connectedSsid = "Disconnected";
        }
    }

    EventRefresh {
        active: root.monitoring
        command: ["stdbuf", "-oL", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.NetworkManager"]
        pattern: /WirelessEnabled|ActiveAccessPoint|StateChanged|ActiveConnections|PrimaryConnection|NameOwnerChanged/
        fallbackInterval: 2000
        onRefresh: {
            if (!wifiGetProc.running)
                wifiGetProc.running = true;

        }
    }

    Process {
        id: wifiGetProc

        command: ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/wifi.py", "status"]

        stdout: SplitParser {
            onRead: (data) => {
                if (!data)
                    return ;

                try {
                    let st = JSON.parse(data.trim());
                    root.isActive = st.radio;
                    root.connectedSsid = st.connected_ssid || "Disconnected";
                } catch (e) {
                }
            }
        }

    }

    Process {
        id: wifiSetProc

        onRunningChanged: {
            if (!running && root.monitoring)
                wifiGetProc.running = true;

        }
    }

    Process {
        id: wifiScanProc

        command: ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/wifi.py", "scan"]

        stdout: SplitParser {
            onRead: (data) => {
                if (!data)
                    return ;

                try {
                    let list = JSON.parse(data.trim());
                    if (Array.isArray(list))
                        root.wifiList = list;

                } catch (e) {
                }
            }
        }

    }

    Process {
        id: wifiConnectProc

        property bool hasResult: false

        onRunningChanged: {
            if (!running && root.monitoring) {
                wifiGetProc.running = true;
                root.scan(true);
            }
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
                    wifiConnectProc.hasResult = true;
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
