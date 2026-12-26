import QtQuick
import qs.Core
import qs.Modules.Notifications.Components

Item {
    id: root

    property var notifData
    property bool expanded: false

    onNotifDataChanged: expanded = false
    // BaseNotifLayer adds the card padding to the measured content height.
    implicitHeight: contentRow.implicitHeight

    NotificationContentRow {
        id: contentRow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Constants.panelCardPadding
        notifData: root.notifData
        showTimestamp: false
        expandable: true
        expanded: root.expanded
        onToggleRequested: root.expanded = !root.expanded
    }

    NotificationProgressBar {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Constants.panelCardPadding
        anchors.rightMargin: Constants.panelCardPadding
        notifData: root.notifData
    }

}
