import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components

ColumnLayout {
    id: root

    readonly property int actionHeight: Constants.size3Xl - Constants.size3Xs
    property string titleText: ""
    property string subtitleText: ""
    property string detailText: ""
    property var details: []
    property string iconName: ""
    property bool isActive: false
    property bool canForget: false
    property bool canDisconnect: false
    property bool menuExpanded: false
    property string copiedValue: ""

    signal actionClicked()
    signal connectRequested()
    signal disconnectClicked()
    signal forgetClicked()
    signal menuToggleRequested()
    signal menuCloseRequested()

    Layout.fillWidth: true
    spacing: 0

    Rectangle {
        id: surface

        Layout.fillWidth: true
        implicitHeight: content.implicitHeight
        radius: Constants.sizeMd
        color: rowHover.hovered ? Theme.bgSecondary : Theme.bgTertiary
        border.width: Constants.hairline
        border.color: Theme.border
        clip: true

        ColumnLayout {
            id: content

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 0

            Item {
                Layout.fillWidth: true
                implicitHeight: Constants.size5Xl + Constants.sizeSm

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.menuToggleRequested()
                    cursorShape: Qt.PointingHandCursor
                }

                HoverHandler {
                    id: rowHover
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Constants.sizeSm
                    anchors.rightMargin: Constants.sizeSm
                    spacing: Constants.sizeSm

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: Constants.size3Xl
                        implicitHeight: Constants.size3Xl
                        radius: Constants.sizeSm
                        color: Theme.bgSecondary

                        SvgIcon {
                            anchors.centerIn: parent
                            icon: root.iconName
                            iconColor: root.isActive ? Theme.accent : Theme.fg
                            iconSize: Constants.sizeMd
                            flat: true
                        }

                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Constants.hairline

                        ThemedText {
                            text: root.titleText
                            color: Theme.fg
                            font.bold: true
                            customSize: Constants.sizeSm
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        ThemedText {
                            text: [root.subtitleText, root.detailText].filter((s) => {
                                return s !== "";
                            }).join(" · ")
                            color: Theme.muted
                            customSize: Constants.captionSize
                            textFormat: Text.PlainText
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            visible: text !== ""
                        }

                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: Constants.size2Xs + Constants.size3Xs
                        implicitHeight: Constants.size2Xs + Constants.size3Xs
                        radius: implicitWidth / 2
                        color: Theme.accent
                        visible: root.isActive
                    }

                    SvgIcon {
                        Layout.alignment: Qt.AlignVCenter
                        icon: "chevron-down"
                        rotation: root.menuExpanded ? 180 : 0
                        iconColor: Theme.muted
                        iconSize: Constants.sizeMd
                        flat: true

                        Behavior on rotation {
                            enabled: Constants.durationFactor > 0

                            NumberAnimation {
                                duration: Constants.animFast
                            }

                        }

                    }

                }

            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Constants.sizeSm
                Layout.rightMargin: Constants.sizeSm
                Layout.bottomMargin: Constants.sizeSm
                spacing: Constants.sizeXs
                visible: root.menuExpanded && root.details.some((detail) => {
                    return detail.value !== undefined && detail.value !== null && detail.value !== "";
                })

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Constants.hairline
                    color: Theme.border
                }

                Repeater {
                    model: root.details.filter((detail) => {
                        return detail.value !== undefined && detail.value !== null && detail.value !== "";
                    })

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Constants.size3Xs

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Constants.sizeSm

                            ThemedText {
                                text: modelData.label
                                color: Theme.muted
                                customSize: Constants.captionSize
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Item {
                                Layout.fillWidth: true
                                implicitWidth: valueRow.implicitWidth
                                implicitHeight: valueRow.implicitHeight

                                RowLayout {
                                    id: valueRow

                                    anchors.right: parent.right
                                    spacing: Constants.size3Xs

                                    ThemedText {
                                        text: modelData.copyable && root.copiedValue === String(modelData.value) ? "Copied" : String(modelData.value)
                                        color: Theme.fg
                                        customSize: Constants.captionSize
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignRight
                                    }

                                    SvgIcon {
                                        visible: modelData.copyable === true
                                        icon: root.copiedValue === String(modelData.value) ? "check" : "clipboard"
                                        iconColor: root.copiedValue === String(modelData.value) ? Theme.accent : Theme.muted
                                        iconSize: Constants.sizeSm
                                        flat: true
                                    }

                                }

                                TapHandler {
                                    enabled: modelData.copyable === true
                                    onTapped: {
                                        const value = String(modelData.value);
                                        Quickshell.execDetached(["wl-copy", "--", value]);
                                        root.copiedValue = value;
                                        copiedTimer.restart();
                                    }
                                }

                                HoverHandler {
                                    enabled: modelData.copyable === true
                                    cursorShape: Qt.PointingHandCursor
                                }

                            }

                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 3
                            radius: Constants.size3Xs
                            color: Theme.bgSecondary
                            visible: modelData.progress !== undefined

                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(100, Number(modelData.progress) || 0)) / 100
                                height: parent.height
                                radius: parent.radius
                                color: Theme.accent
                            }

                        }

                    }

                }

            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Constants.sizeSm
                Layout.rightMargin: Constants.sizeSm
                Layout.bottomMargin: Constants.sizeSm
                spacing: Constants.sizeXs
                visible: root.menuExpanded

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Constants.sizeXs
                    visible: root.canForget

                    Repeater {
                        model: ["Settings", "Forget"]

                        Rectangle {
                            implicitWidth: actionText.implicitWidth + Constants.sizeSm
                            implicitHeight: root.actionHeight
                            radius: Constants.sizeXs
                            color: actionHover.hovered ? Theme.bgSecondary : Theme.bgTertiary
                            border.width: Constants.hairline
                            border.color: Theme.border

                            ThemedText {
                                id: actionText

                                anchors.centerIn: parent
                                text: modelData
                                color: modelData === "Forget" ? Theme.accentComplementary : Theme.fg
                                customSize: Constants.captionSize
                            }

                            TapHandler {
                                onTapped: {
                                    if (modelData === "Settings")
                                        root.actionClicked();
                                    else
                                        root.forgetClicked();
                                    root.menuCloseRequested();
                                }
                            }

                            HoverHandler {
                                id: actionHover

                                cursorShape: Qt.PointingHandCursor
                            }

                            Behavior on color {
                                enabled: Constants.durationFactor > 0

                                ColorAnimation {
                                    duration: Constants.animUltraFast
                                }

                            }

                        }

                    }

                }

                Item {
                    Layout.fillWidth: true
                }

                Rectangle {
                    implicitWidth: primaryLabel.implicitWidth + Constants.sizeLg
                    implicitHeight: root.actionHeight
                    radius: Constants.sizeXs
                    color: primaryHover.hovered ? Theme.bgSecondary : Theme.bgTertiary
                    border.width: Constants.hairline
                    border.color: Theme.border

                    ThemedText {
                        id: primaryLabel

                        anchors.centerIn: parent
                        text: root.isActive ? "Disconnect" : "Connect"
                        color: root.isActive ? Theme.fg : Theme.accent
                        font.bold: true
                        customSize: Constants.captionSize
                    }

                    TapHandler {
                        onTapped: {
                            if (root.isActive)
                                root.disconnectClicked();
                            else
                                root.connectRequested();
                            root.menuCloseRequested();
                        }
                    }

                    HoverHandler {
                        id: primaryHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    Behavior on color {
                        enabled: Constants.durationFactor > 0

                        ColorAnimation {
                            duration: Constants.animUltraFast
                        }

                    }

                }

            }

        }

        Behavior on implicitHeight {
            enabled: Constants.durationFactor > 0

            NumberAnimation {
                duration: Constants.animFast
            }

        }

    }

    Timer {
        id: copiedTimer

        interval: 1200
        onTriggered: root.copiedValue = ""
    }

}
