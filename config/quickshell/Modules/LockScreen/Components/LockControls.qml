import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    required property bool active
    property bool menuOpen: false
    property string pending: ""

    onActiveChanged: {
        if (!active) {
            menuOpen = false;
        }
    }
    onMenuOpenChanged: {
        pending = "";
        confirmation.stop();
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -Constants.size2Xl
        visible: root.menuOpen
        onPressed: root.menuOpen = false
    }

    Rectangle {
        id: status

        anchors.top: parent.top
        anchors.right: parent.right
        width: indicators.implicitWidth + Constants.sizeXs
        height: Math.max(Constants.size4Xl, indicators.implicitHeight + Constants.sizeXs)
        radius: height / 2
        color: Qt.alpha(Theme.opaqueBg, Constants.lockSurfaceOpacity)
        border.color: Theme.border
        border.width: Constants.hairline

        RowLayout {
            id: indicators

            anchors.centerIn: parent
            spacing: Constants.sizeXs

            ThemedText {
                id: battery

                Layout.leftMargin: Constants.sizeSm
                visible: SystemInfoService.hasBattery
                text: SystemInfoService.batteryPercentage
                font.weight: Font.DemiBold
            }

            ThemedText {
                id: layoutLabel

                Layout.leftMargin: battery.visible ? 0 : Constants.sizeSm
                visible: CompositorService.isHyprland && text.length > 0
                text: HyprlandService.keyboardLayout.toUpperCase()
                font.weight: Font.DemiBold
            }

            Rectangle {
                visible: battery.visible || layoutLabel.visible
                implicitWidth: Constants.hairline
                implicitHeight: Constants.sizeLg
                color: Theme.bgPressed
            }

            SvgIconButton {
                flat: true
                icon: "power"
                padding: Constants.sizeXs
                bgColor: root.menuOpen ? Theme.bgAccent : Qt.alpha(Theme.bg, 0)
                iconColor: root.menuOpen || hovered ? Theme.accent : Theme.fg
                onClicked: (mouse) => {
                    if (mouse.button === Qt.LeftButton)
                        root.menuOpen = !root.menuOpen;

                }
            }

        }

    }

    Timer {
        id: confirmation

        interval: Constants.lockConfirmDelay
        onTriggered: root.pending = ""
    }

    Rectangle {
        anchors.top: status.bottom
        anchors.topMargin: Constants.sizeXs
        anchors.right: parent.right
        width: actions.implicitWidth + Constants.sizeSm
        height: actions.implicitHeight + Constants.sizeSm
        radius: Constants.panelCardRadius
        color: Theme.opaqueBg
        border.color: Theme.border
        border.width: Constants.hairline
        enabled: root.menuOpen
        opacity: root.menuOpen ? 1 : 0
        visible: opacity > 0

        ColumnLayout {
            id: actions

            anchors.centerIn: parent
            spacing: Constants.size2Xs

            Repeater {
                model: [{
                    "icon": "moon",
                    "command": "suspend",
                    "label": "Suspend"
                }, {
                    "icon": "reload",
                    "command": "reboot",
                    "label": "Restart"
                }, {
                    "icon": "power",
                    "command": "poweroff",
                    "label": "Shut down"
                }]

                SvgIconButton {
                    required property var modelData

                    Layout.fillWidth: true
                    useCustomWidth: true
                    contentAlignment: Qt.AlignLeft
                    flat: true
                    icon: modelData.icon
                    textIcon: root.pending === modelData.command ? "Confirm " + modelData.label.toLowerCase() : modelData.label
                    iconColor: root.pending === modelData.command ? Theme.accent : Theme.fg
                    onClicked: (mouse) => {
                        if (mouse.button !== Qt.LeftButton)
                            return ;

                        if (root.pending === modelData.command) {
                            root.menuOpen = false;
                            Quickshell.execDetached(["systemctl", modelData.command]);
                        } else {
                            root.pending = modelData.command;
                            confirmation.restart();
                        }
                    }
                }

            }

        }

        Behavior on opacity {
            NumberAnimation {
                duration: Constants.animFast
            }

        }

    }

}
