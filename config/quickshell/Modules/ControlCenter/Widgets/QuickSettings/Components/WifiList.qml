import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Components

Rectangle {
    id: root

    property bool expanded: false
    property bool isActive: false
    property var wifiList: []
    property bool isScanning: false
    property bool timedOut: false
    property bool isVisible: true
    property string connectionStatus: ""
    property string expandedSsid: ""
    readonly property var savedList: {
        let res = [];
        for (let i = 0; i < root.wifiList.length; i++) {
            if (root.wifiList[i].saved || root.wifiList[i].active)
                res.push(root.wifiList[i]);

        }
        return res;
    }
    readonly property var availableList: {
        let res = [];
        for (let i = 0; i < root.wifiList.length; i++) {
            if (!root.wifiList[i].saved && !root.wifiList[i].active)
                res.push(root.wifiList[i]);

        }
        return res;
    }

    signal connect(string ssid)
    signal refreshRequested()

    function getWifiIcon(signal) {
        let sig = parseInt(signal) || 0;
        if (sig <= 25)
            return "wifi-0";

        if (sig <= 50)
            return "wifi-1";

        if (sig <= 75)
            return "wifi-2";

        return "wifi";
    }

    function getSignalQuality(signal) {
        let sig = Number(signal) || 0;
        if (sig < 30)
            return "Weak";

        if (sig < 55)
            return "Fair";

        if (sig < 75)
            return "Good";

        return "Excellent";
    }

    function getSecurity(network) {
        const security = String(network.security || "").trim();
        return (!security || security === "--") ? "Open" : security;
    }

    function wifiDetailsFor(network) {
        return [{
            "label": "Frequency",
            "value": String(network.frequency || "")
        }, {
            "label": "Security",
            "value": getSecurity(network)
        }, {
            "label": "Signal",
            "value": getSignalQuality(network.signal)
        }];
    }

    onExpandedChanged: {
        if (!expanded)
            expandedSsid = "";

    }
    Layout.fillWidth: true
    Layout.fillHeight: expanded
    implicitHeight: expanded ? Math.max(wifiListCol.implicitHeight, 80) : 0
    opacity: expanded ? 1 : 0
    visible: opacity > 0
    clip: true
    radius: 0
    color: Qt.alpha(Theme.bg, 0)
    border.width: 0

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Constants.sizeSm
        visible: root.expanded && root.wifiList.length === 0

        Item {
            Layout.alignment: Qt.AlignHCenter
            width: Constants.size2Xl
            height: Constants.size2Xl
            visible: root.isScanning

            SvgIcon {
                anchors.centerIn: parent
                icon: "reload"
                iconColor: Theme.accent
                iconSize: Constants.sizeLg
                flat: true
            }

            RotationAnimation on rotation {
                from: 0
                to: 360
                duration: Constants.animExpressive * 2
                loops: Animation.Infinite
                running: root.expanded && root.isScanning && root.wifiList.length === 0 && Constants.durationFactor > 0
            }

        }

        SvgIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: "wifi-off"
            iconColor: Theme.muted
            iconSize: Constants.size2Xl
            flat: true
            visible: !root.isScanning
        }

        ThemedText {
            Layout.alignment: Qt.AlignHCenter
            text: root.isScanning ? "Searching for networks..." : "No networks found"
            color: root.isScanning ? Theme.fg : Theme.muted
            font.bold: root.isScanning
        }

        ThemedText {
            Layout.alignment: Qt.AlignHCenter
            text: "Make sure Wi-Fi is turned on or tap reload"
            color: Theme.muted
            customSize: Constants.sizeXs + Constants.size3Xs
            visible: !root.isScanning
        }

    }

    ColumnLayout {
        id: wifiListCol

        anchors.fill: parent
        visible: root.expanded && (root.wifiList.length > 0 || root.connectionStatus !== "")

        ThemedText {
            Layout.fillWidth: true
            visible: root.connectionStatus !== ""
            text: root.connectionStatus
            color: root.connectionStatus === "Connected" ? Theme.accent : Theme.muted
            customSize: Constants.sizeXs + Constants.size3Xs
            elide: Text.ElideRight
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.wifiList.length > 0
            contentWidth: availableWidth
            clip: true
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            ColumnLayout {
                width: parent.width
                spacing: Constants.sizeSm

                // Saved / Known Networks
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Constants.sizeXs
                    visible: root.savedList.length > 0

                    ThemedText {
                        text: "SAVED NETWORKS"
                        customSize: Constants.sizeXs + Constants.size3Xs
                        font.weight: Font.Bold
                        font.letterSpacing: Constants.sectionLetterSpacing
                        color: Theme.muted
                        Layout.fillWidth: true
                        Layout.leftMargin: Constants.size2Xs
                    }

                    Repeater {
                        model: root.savedList

                        ControlCenterListDelegate {
                            id: savedWifiDelegate

                            property string wifiIp: ""
                            property string wifiSpeed: ""
                            property int detailsRequestId: 0

                            Layout.fillWidth: true
                            width: parent.width
                            titleText: modelData.ssid
                            subtitleText: modelData.active ? "Connected" : "Saved"
                            detailText: root.getSecurity(modelData)
                            details: modelData.active ? root.wifiDetailsFor(modelData).concat([{
                                "label": "IP address",
                                "value": wifiIp,
                                "copyable": true
                            }, {
                                "label": "Link speed",
                                "value": wifiSpeed
                            }]) : root.wifiDetailsFor(modelData)
                            iconName: root.getWifiIcon(modelData.signal)
                            isActive: modelData.active
                            menuExpanded: root.expandedSsid === modelData.ssid
                            onMenuToggleRequested: root.expandedSsid = root.expandedSsid === modelData.ssid ? "" : modelData.ssid
                            onMenuCloseRequested: root.expandedSsid = ""
                            canForget: true
                            canDisconnect: modelData.active
                            onConnectRequested: root.connect(modelData.ssid)
                            onActionClicked: {
                                settingsProc.running = true;
                            }
                            onDisconnectClicked: {
                                disconnectProc.command = ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/wifi.py", "disconnect", modelData.ssid];
                                disconnectProc.running = true;
                            }
                            onForgetClicked: {
                                forgetProc.command = ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/wifi.py", "forget", modelData.ssid];
                                forgetProc.running = true;
                            }
                            onMenuExpandedChanged: {
                                detailsRequestId++;
                                wifiDetailsProc.running = false;
                                wifiIp = "";
                                wifiSpeed = "";
                                if (menuExpanded && modelData.active && modelData.device) {
                                    wifiDetailsProc.requestId = detailsRequestId;
                                    wifiDetailsProc.command = ["python3", Quickshell.shellDir + "/Modules/ControlCenter/scripts/wifi.py", "details", String(modelData.device), String(modelData.ssid)];
                                    wifiDetailsProc.running = true;
                                }
                            }

                            Process {
                                id: wifiDetailsProc

                                property int requestId: 0

                                command: []

                                stdout: StdioCollector {
                                    id: wifiDetailsOutput

                                    onStreamFinished: {
                                        if (wifiDetailsProc.requestId !== savedWifiDelegate.detailsRequestId || !savedWifiDelegate.menuExpanded || !modelData.active)
                                            return ;

                                        try {
                                            const result = JSON.parse(text);
                                            savedWifiDelegate.wifiIp = String(result.ip || "");
                                            savedWifiDelegate.wifiSpeed = String(result.speed || "");
                                        } catch (e) {
                                        }
                                    }
                                }

                            }

                        }

                    }

                }

                // Available Networks (Never connected)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Constants.sizeXs
                    visible: root.availableList.length > 0

                    ThemedText {
                        text: "AVAILABLE NETWORKS"
                        customSize: Constants.sizeXs + Constants.size3Xs
                        font.weight: Font.Bold
                        font.letterSpacing: Constants.sectionLetterSpacing
                        color: Theme.muted
                        Layout.fillWidth: true
                        Layout.leftMargin: Constants.size2Xs
                    }

                    Repeater {
                        model: root.availableList

                        ControlCenterListDelegate {
                            Layout.fillWidth: true
                            width: parent.width
                            titleText: modelData.ssid
                            subtitleText: root.getSecurity(modelData)
                            details: root.wifiDetailsFor(modelData)
                            iconName: root.getWifiIcon(modelData.signal)
                            isActive: false
                            menuExpanded: root.expandedSsid === modelData.ssid
                            onMenuToggleRequested: root.expandedSsid = root.expandedSsid === modelData.ssid ? "" : modelData.ssid
                            onMenuCloseRequested: root.expandedSsid = ""
                            onConnectRequested: root.connect(modelData.ssid)
                        }

                    }

                }

            }

        }

    }

    Process {
        id: settingsProc

        command: ["nm-connection-editor"]
    }

    Process {
        id: disconnectProc

        onRunningChanged: {
            if (!running)
                root.refreshRequested();

        }
    }

    Process {
        id: forgetProc

        onRunningChanged: {
            if (!running)
                root.refreshRequested();

        }
    }

    transform: Translate {
        y: root.expanded ? 0 : -Constants.sizeSm

        Behavior on y {
            NumberAnimation {
                duration: Constants.animNormal
                easing.type: Easing.OutCubic
            }

        }

    }

    Behavior on Layout.preferredHeight {
        NumberAnimation {
            duration: Constants.animNormal
            easing.type: root.expanded ? Easing.OutExpo : Easing.OutCubic
        }

    }

    Behavior on opacity {
        NumberAnimation {
            duration: Constants.animNormal
            easing.type: root.expanded ? Easing.Linear : Easing.OutCubic
        }

    }

}
