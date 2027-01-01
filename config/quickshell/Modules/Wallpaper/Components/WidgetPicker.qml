import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Modules.Settings.Components

Rectangle {
    id: root

    required property var entries
    property bool widgetsEnabled: false

    signal picked(string key)
    signal removed(string key)
    signal canceled()
    signal accepted()

    width: Math.min(400, parent.width - 2 * Constants.size2Xl)
    height: Math.min(form.implicitHeight + 2 * Constants.sizeSm, parent.height - 2 * Constants.size2Xl)
    radius: Constants.size2Xl
    color: Theme.bg

    // Keep clicks on labels and gaps from reaching the desktop underneath.
    MouseArea {
        anchors.fill: parent
    }

    ColumnLayout {
        id: form

        anchors.fill: parent
        anchors.margins: Constants.sizeSm
        spacing: Constants.sizeXs

        RowLayout {
            Layout.fillWidth: true

            ThemedText {
                Layout.fillWidth: true
                text: "Widgets"
                customSize: Constants.sizeLg
                font.weight: Font.DemiBold
            }

            SvgIconButton {
                icon: "x"
                padding: Constants.sizeXs
                onClicked: root.canceled()

                ThemedTooltip {
                    visible: parent.hovered
                    text: "Cancel changes"
                }

            }

            ThemedButton {
                text: "Done"
                primary: true
                onClicked: root.accepted()
            }

        }

        SettingToggle {
            Layout.fillWidth: true
            label: "Show widgets on desktop"
            bindTarget: root
            bindProperty: "widgetsEnabled"
        }

        ListView {
            id: list

            readonly property int rowHeight: Constants.size5Xl

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            Layout.preferredHeight: count * rowHeight + Math.max(0, count - 1) * spacing
            model: root.entries
            spacing: Constants.size2Xs
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Controls.ScrollIndicator.vertical: Controls.ScrollIndicator {
            }

            delegate: Rectangle {
                id: entry

                required property var modelData

                width: list.width
                height: list.rowHeight
                radius: Constants.sizeSm
                color: hit.containsMouse ? Theme.bgHover : Theme.bgSecondary

                MouseArea {
                    id: hit

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(entry.modelData.key)
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Constants.sizeSm
                    anchors.rightMargin: Constants.sizeXs
                    spacing: Constants.sizeSm

                    SvgIcon {
                        flat: true
                        icon: entry.modelData.icon
                        iconColor: Theme.accent
                    }

                    ThemedText {
                        Layout.fillWidth: true
                        text: entry.modelData.label
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    SvgIconButton {
                        visible: entry.modelData.active
                        icon: "minus"
                        padding: Constants.sizeXs
                        onClicked: root.removed(entry.modelData.key)

                        ThemedTooltip {
                            visible: parent.hovered
                            text: "Remove"
                        }

                    }

                    SvgIconButton {
                        icon: entry.modelData.active ? "pencil" : "plus"
                        padding: Constants.sizeXs
                        onClicked: root.picked(entry.modelData.key)

                        ThemedTooltip {
                            visible: parent.hovered
                            text: entry.modelData.active ? "Edit" : "Add"
                        }

                    }

                }

            }

        }

    }

}
