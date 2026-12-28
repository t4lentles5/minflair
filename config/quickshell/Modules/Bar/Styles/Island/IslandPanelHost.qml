import QtQuick

Item {
    id: host

    required property QtObject islandBar
    required property QtObject islandComponents
    required property string pill
    required property bool selected
    readonly property string panel: selected ? islandBar.effectivePanel : ""
    readonly property Loader current: {
        switch (panel) {
        case "dashboard": return dashboard;
        case "controlCenter": return controls;
        case "notificationsCenter": return notifications;
        default: return transient;
        }
    }
    readonly property Item item: current.item

    anchors.top: parent.top
    anchors.horizontalCenter: parent.horizontalCenter
    width: item?.implicitWidth || parent.width
    height: item?.implicitHeight || parent.height

    // Prepare each frequent panel only in the pill that will display it.
    // Keep the current owner until closing if playback changes the routing.
    component PreparedPanel: Loader {
        required property string panelName
        readonly property bool showing: host.panel === panelName
        readonly property string owner: host.islandBar.activePanelName === panelName && host.islandBar.currentIslandTarget !== ""
            ? host.islandBar.currentIslandTarget : host.islandBar.getTargetPill(panelName)

        active: host.islandBar.panelsEnabled && owner === host.pill
        asynchronous: true
        visible: showing
        sourceComponent: host.islandComponents.getComponent(panelName)
    }

    PreparedPanel {
        id: dashboard
        panelName: "dashboard"
    }

    PreparedPanel {
        id: controls
        panelName: "controlCenter"
    }

    PreparedPanel {
        id: notifications
        panelName: "notificationsCenter"
    }

    Loader {
        id: transient

        anchors.fill: parent
        active: host.islandBar.panelsEnabled && host.panel !== "" && host.current === transient
        sourceComponent: active ? host.islandComponents.getComponent(host.panel) : null
        onLoaded: {
            if (host.islandBar.needsFocus)
                host.islandBar.triggerFocus();
        }
    }
}
