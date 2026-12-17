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
    property var btList: []
    property bool isScanning: false
    property bool timedOut: false
    property bool isVisible: true
    property string connectionStatus: ""
    property bool isConnecting: false
    property string expandedMac: ""
    readonly property var pairedList: {
        let res = [];
        for (let i = 0; i < root.btList.length; i++) {
            if (root.btList[i].paired || root.btList[i].connected)
                res.push(root.btList[i]);

        }
        return res;
    }
    readonly property var availableList: {
        let res = [];
        for (let i = 0; i < root.btList.length; i++) {
            if (!root.btList[i].paired && !root.btList[i].connected)
                res.push(root.btList[i]);

        }
        return res;
    }

    signal connect(string mac)
    signal refreshRequested()

    function deviceIcon(device) {
        if (device.icon) {
            const systemIcon = Quickshell.iconPath(device.icon, true);
            if (systemIcon)
                return systemIcon;

        }
        return Quickshell.shellDir + "/assets/bluetooth.svg";
    }

    function deviceType(icon) {
        const value = String(icon || "").toLowerCase();
        if (value.includes("headset"))
            return "Headset";

        if (value.includes("headphone"))
            return "Headphones";

        if (value.includes("speaker") || value.includes("audio"))
            return "Audio device";

        if (value.includes("phone"))
            return "Phone";

        if (value.includes("computer") || value.includes("laptop"))
            return "Computer";

        if (value.includes("keyboard"))
            return "Keyboard";

        if (value.includes("mouse"))
            return "Mouse";

        if (value.includes("game"))
            return "Game controller";

        if (value.includes("printer"))
            return "Printer";

        if (value.includes("camera"))
            return "Camera";

        return "";
    }

    function deviceDetails(device) {
        const details = [];
        if (device.battery !== undefined && device.battery !== null) {
            const battery = Number(device.battery);
            details.push({
                "label": "Battery",
                "value": battery + "%",
                "progress": battery
            });
        }
        const type = deviceType(device.icon);
        if (type)
            details.push({
            "label": "Device type",
            "value": type
        });

        if (device.trusted !== undefined && device.trusted !== null)
            details.push({
            "label": "Trusted",
            "value": device.trusted ? "Yes" : "No"
        });

        details.push({
            "label": "Address",
            "value": String(device.mac || ""),
            "copyable": true
        });
        return details;
    }

    onExpandedChanged: {
        if (!expanded)
            expandedMac = "";

    }
    Layout.fillWidth: true
    Layout.fillHeight: expanded
    implicitHeight: expanded ? Math.max(btListCol.implicitHeight, 80) : 0
    opacity: expanded ? 1 : 0
    visible: opacity > 0
    clip: true
    radius: 0
    color: Qt.alpha(Theme.bg, 0)
    border.width: 0

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Constants.sizeSm
        visible: root.expanded && root.btList.length === 0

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
                running: root.expanded && root.isScanning && root.btList.length === 0 && Constants.durationFactor > 0
            }

        }

        SvgIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: "bluetooth-off"
            iconColor: Theme.muted
            iconSize: Constants.size2Xl
            flat: true
            visible: !root.isScanning
        }

        ThemedText {
            Layout.alignment: Qt.AlignHCenter
            text: root.isScanning ? "Searching for devices..." : "No devices found"
            color: root.isScanning ? Theme.fg : Theme.muted
            font.bold: root.isScanning
        }

        ThemedText {
            Layout.alignment: Qt.AlignHCenter
            text: "Make sure device is in pairing mode"
            color: Theme.muted
            customSize: Constants.sizeXs + Constants.size3Xs
            visible: !root.isScanning
        }

    }

    ColumnLayout {
        id: btListCol

        anchors.fill: parent
        visible: root.expanded && (root.btList.length > 0 || root.connectionStatus !== "" || root.isConnecting)

        ThemedText {
            Layout.fillWidth: true
            visible: root.connectionStatus !== "" || root.isConnecting
            text: root.isConnecting ? "Connecting…" : root.connectionStatus
            color: root.connectionStatus === "Connected" ? Theme.accent : Theme.muted
            customSize: Constants.sizeXs + Constants.size3Xs
            elide: Text.ElideRight
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.btList.length > 0
            contentWidth: availableWidth
            clip: true
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            ColumnLayout {
                width: parent.width
                spacing: Constants.sizeSm

                // Paired / My Devices
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Constants.sizeXs
                    visible: root.pairedList.length > 0

                    ThemedText {
                        text: "PAIRED DEVICES"
                        customSize: Constants.sizeXs + Constants.size3Xs
                        font.weight: Font.Bold
                        font.letterSpacing: Constants.sectionLetterSpacing
                        color: Theme.muted
                        Layout.fillWidth: true
                        Layout.leftMargin: Constants.size2Xs
                    }

                    Repeater {
                        model: root.pairedList

                        ControlCenterListDelegate {
                            Layout.fillWidth: true
                            width: parent.width
                            titleText: modelData.name
                            subtitleText: modelData.connected ? "Connected" : "Paired"
                            details: root.deviceDetails(modelData)
                            iconName: root.deviceIcon(modelData)
                            isActive: modelData.connected
                            menuExpanded: root.expandedMac === modelData.mac
                            onMenuToggleRequested: root.expandedMac = root.expandedMac === modelData.mac ? "" : modelData.mac
                            onMenuCloseRequested: root.expandedMac = ""
                            canForget: true
                            canDisconnect: modelData.connected
                            onConnectRequested: root.connect(modelData.mac)
                            onActionClicked: {
                                settingsProc.running = true;
                            }
                            onDisconnectClicked: {
                                disconnectProc.command = ["bluetoothctl", "disconnect", modelData.mac];
                                disconnectProc.running = true;
                            }
                            onForgetClicked: {
                                forgetProc.command = ["bluetoothctl", "remove", modelData.mac];
                                forgetProc.running = true;
                            }
                        }

                    }

                }

                // Available Devices (Never connected)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Constants.sizeXs
                    visible: root.availableList.length > 0

                    ThemedText {
                        text: "AVAILABLE DEVICES"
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
                            titleText: modelData.name
                            subtitleText: "Available"
                            iconName: root.deviceIcon(modelData)
                            details: root.deviceDetails(modelData)
                            isActive: false
                            menuExpanded: root.expandedMac === modelData.mac
                            onMenuToggleRequested: root.expandedMac = root.expandedMac === modelData.mac ? "" : modelData.mac
                            onMenuCloseRequested: root.expandedMac = ""
                            onConnectRequested: root.connect(modelData.mac)
                        }

                    }

                }

            }

        }

    }

    Process {
        id: settingsProc

        command: ["blueman-manager"]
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
