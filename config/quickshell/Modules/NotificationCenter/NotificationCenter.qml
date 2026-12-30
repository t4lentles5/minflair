import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Core.Windows
import qs.Modules.NotificationCenter.Components

Item {
    id: root

    property var notificationService
    readonly property var currentTime: visible ? SystemInfoService.currentTime : null
    property bool controlCenterOpen: false
    property bool isClearingAll: false
    property var expandedGroups: ({
    })
    readonly property int historyCount: notificationService && notificationService.historyList ? notificationService.historyList.count : 0
    // Keep the panel through the closing animation, then detach history updates.
    readonly property var groupedModel: visible ? buildGroups() : []

    function buildGroups() {
        if (!notificationService || !notificationService.historyList)
            return [];

        let groups = [];
        const groupsByKey = Object.create(null);
        let total = notificationService.historyList.count;
        for (let i = 0; i < total; i++) {
            let row = notificationService.historyList.get(i);
            let nd = row ? row.notifData : null;
            if (!nd)
                continue;

            let appName = (nd.appName || "").trim();
            if (appName === "")
                appName = "Other";

            let key = appName.toLowerCase();
            let group = groupsByKey[key];
            if (!group) {
                group = {
                    "key": key,
                    "appName": appName,
                    "iconData": nd,
                    "latest": nd,
                    "latestIndex": 0,
                    "items": []
                };
                groupsByKey[key] = group;
                groups.push(group);
            }
            group.items.push(nd);
            if (!group.iconData.appIcon) {
                if (nd.appIcon)
                    group.iconData = nd;
                else if (!group.iconData.image && nd.image)
                    group.iconData = nd;
            }
            if ((nd.timestamp || 0) > (group.latest.timestamp || 0)) {
                group.latest = nd;
                group.latestIndex = group.items.length - 1;
            }

        }
        return groups;
    }

    function toggleGroup(key) {
        if (!key)
            return ;

        let next = Object.assign({
        }, expandedGroups);
        if (next[key])
            delete next[key];
        else
            next[key] = true;
        expandedGroups = next;
    }

    function clearGroup(group) {
        if (!group || !group.items || !notificationService)
            return ;

        let ids = [];
        for (let i = 0; i < group.items.length; i++) {
            if (group.items[i].notificationId)
                ids.push(group.items[i].notificationId);

        }
        if (ids.length > 0)
            notificationService.removeNotifications(ids);

    }

    function startClearAllAnimation() {
        if (isClearingAll || !notificationService || root.historyCount === 0)
            return ;

        isClearingAll = true;
    }

    onVisibleChanged: {
        if (!visible)
            isClearingAll = false;

    }
    implicitWidth: 400
    implicitHeight: PanelMetrics.notificationCenterHeight

    ColumnLayout {
        anchors.fill: parent
        spacing: Constants.panelCardSpacing

        RowLayout {
            id: header

            Layout.fillWidth: true
            spacing: Constants.sizeXs

            ThemedText {
                text: "Notifications"
                customSize: Constants.sizeLg
                font.bold: true
            }

            Rectangle {
                visible: root.historyCount > 0
                implicitHeight: Constants.sizeXl
                implicitWidth: Math.max(implicitHeight, countLabel.implicitWidth + Constants.sizeSm)
                radius: height / 2
                color: Theme.bgAccent

                ThemedText {
                    id: countLabel

                    anchors.centerIn: parent
                    text: root.historyCount
                    customSize: Constants.captionSize
                    font.bold: true
                }
            }

            Item { Layout.fillWidth: true }

            SvgIconButton {
                id: mute

                isActive: root.notificationService?.dndEnabled ?? false
                icon: isActive ? "bell-off" : "bell"
                iconColor: isActive ? Theme.bg : Theme.fg
                padding: Constants.sizeXs
                onClicked: {
                    if (root.notificationService)
                        root.notificationService.dndEnabled = !isActive;
                }

                ThemedTooltip {
                    visible: mute.hovered
                    text: mute.isActive ? "Unmute" : "Mute"
                }
            }

            SvgIconButton {
                id: clearAll

                icon: "trash"
                padding: Constants.sizeXs
                disabled: root.historyCount === 0 || root.isClearingAll
                onClicked: root.startClearAllAnimation()

                ThemedTooltip {
                    visible: clearAll.hovered
                    text: "Clear all"
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Constants.sizeXs

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ColumnLayout {
                    id: emptyState

                    anchors.centerIn: parent
                    spacing: Constants.sizeSm
                    visible: opacity > 0
                    opacity: (root.historyCount === 0 && !root.isClearingAll) ? 1 : 0

                    SvgIcon {
                        icon: "bell-check"
                        iconSize: Constants.size3Xl
                        iconColor: Theme.accent
                        Layout.alignment: Qt.AlignHCenter
                        flat: true
                    }

                    ThemedText {
                        text: "All caught up"
                        color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Constants.animNormal
                            easing.type: Easing.OutCubic
                        }

                    }

                }

                Item {
                    id: listContainer

                    anchors.fill: parent
                    visible: root.groupedModel.length > 0 || root.isClearingAll
                    opacity: root.isClearingAll ? 0 : 1
                    x: root.isClearingAll ? 40 : 0
                    scale: root.isClearingAll ? 0.94 : 1
                    transformOrigin: Item.Center

                    ListView {
                        id: historyView

                        anchors.fill: parent
                        interactive: contentHeight > height
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollIndicator.vertical: ScrollIndicator {}
                        model: root.groupedModel
                        spacing: Constants.panelCardSpacing

                        displaced: Transition {
                            NumberAnimation {
                                properties: "y"
                                duration: Constants.animNormal
                                easing.type: Easing.OutQuint
                            }

                        }

                        delegate: Loader {
                            id: row

                            required property var modelData
                            width: historyView.width
                            sourceComponent: modelData.items.length === 1 ? singleNotification : group

                            Component {
                                id: singleNotification

                                NotificationItemDelegate {
                                    width: row.width
                                    currentTime: root.currentTime
                                    notifData: row.modelData.latest
                                    notificationService: root.notificationService
                                }
                            }

                            Component {
                                id: group

                                NotificationGroupDelegate {
                                    width: row.width
                                    expanded: root.expandedGroups[row.modelData.key] === true
                                    currentTime: root.currentTime
                                    groupData: row.modelData
                                    notificationService: root.notificationService
                                    onClearGroupRequested: root.clearGroup(row.modelData)
                                    onToggleRequested: root.toggleGroup(row.modelData.key)
                                }
                            }
                        }

                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Constants.animFast
                            easing.type: Easing.OutQuad
                        }

                    }

                    Behavior on x {
                        NumberAnimation {
                            duration: Constants.animFast
                            easing.type: Easing.OutCubic
                        }

                    }

                    Behavior on scale {
                        NumberAnimation {
                            duration: Constants.animFast
                            easing.type: Easing.OutCubic
                            onRunningChanged: {
                                if (!running && root.isClearingAll) {
                                    if (root.notificationService)
                                        root.notificationService.clearHistory();

                                    root.isClearingAll = false;
                                }
                            }
                        }

                    }

                }

            }

        }

    }

}
