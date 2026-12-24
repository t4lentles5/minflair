import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Rectangle {
    id: root

    property bool expanded: false
    property bool isActive: false
    property bool isScanning: false
    property bool timedOut: false
    property bool isVisible: true
    property string connectionStatus: ""
    property bool isConnecting: false
    required property string emptyIcon
    required property string emptyHint
    required property string emptyText
    required property string scanningText
    required property string knownTitle
    required property string availableTitle
    required property var knownItems
    required property var availableItems
    required property Component knownDelegate
    required property Component availableDelegate
    readonly property bool hasItems: knownItems.length > 0 || availableItems.length > 0

    signal refreshRequested()

    Layout.fillWidth: true
    Layout.fillHeight: expanded
    implicitHeight: expanded ? Math.max(listColumn.implicitHeight, Constants.connectionListMinHeight) : 0
    opacity: expanded ? 1 : 0
    visible: opacity > 0
    clip: true
    radius: 0
    color: Qt.alpha(Theme.bg, 0)
    border.width: 0

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Constants.sizeSm
        visible: root.expanded && !root.hasItems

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
                running: root.visible && root.isVisible && root.expanded && root.isScanning && !root.hasItems && Constants.durationFactor > 0
            }

        }

        SvgIcon {
            Layout.alignment: Qt.AlignHCenter
            icon: root.emptyIcon
            iconColor: Theme.muted
            iconSize: Constants.size2Xl
            flat: true
            visible: !root.isScanning
        }

        ThemedText {
            Layout.alignment: Qt.AlignHCenter
            text: root.isScanning ? root.scanningText : root.emptyText
            color: root.isScanning ? Theme.fg : Theme.muted
            font.bold: root.isScanning
        }

        ThemedText {
            Layout.alignment: Qt.AlignHCenter
            text: root.emptyHint
            color: Theme.muted
            customSize: Constants.sizeXs + Constants.size3Xs
            visible: !root.isScanning
        }

    }

    ColumnLayout {
        id: listColumn

        anchors.fill: parent
        visible: root.expanded && (root.hasItems || root.connectionStatus !== "" || root.isConnecting)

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
            visible: root.hasItems
            contentWidth: availableWidth
            clip: true
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            ColumnLayout {
                width: parent.width
                spacing: Constants.sizeSm

                ConnectionSection {
                    heading: root.knownTitle
                    items: root.knownItems
                    rowDelegate: root.knownDelegate
                }

                ConnectionSection {
                    heading: root.availableTitle
                    items: root.availableItems
                    rowDelegate: root.availableDelegate
                }

            }

        }

    }

    component ConnectionSection: ColumnLayout {
        id: section

        required property string heading
        required property var items
        required property Component rowDelegate

        Layout.fillWidth: true
        spacing: Constants.sizeXs
        visible: items.length > 0

        ThemedText {
            text: section.heading
            customSize: Constants.sizeXs + Constants.size3Xs
            font.weight: Font.Bold
            font.letterSpacing: Constants.sectionLetterSpacing
            color: Theme.muted
            Layout.fillWidth: true
            Layout.leftMargin: Constants.size2Xs
        }

        Repeater {
            model: section.items
            delegate: section.rowDelegate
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
