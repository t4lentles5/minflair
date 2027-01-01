import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

DesktopWidgetFrame {
    id: root

    property bool preview: false
    property bool editing: false
    readonly property int textSize: appearance.textSize ?? Constants.sizeMd

    function submit() {
        if (TaskStore.add(body.text)) {
            body.clear();
            Qt.callLater(() => {
                return list.positionViewAtBeginning();
            });
        }
    }

    function finish() {
        editing = false;
        body.focus = false;
    }

    appearance: SettingsService.desktopTasksAppearance
    defaultPosition: preset(0.983871, 0.4479, 416, 381)
    position: SettingsService.desktopTasksPositions[output]
    naturalWidth: 288
    naturalHeight: 264

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Constants.sizeMd
        spacing: Constants.sizeXs
        enabled: !root.preview && TaskStore.ready

        RowLayout {
            Layout.fillWidth: true

            Rectangle {
                implicitWidth: Constants.sizeXs
                implicitHeight: width
                radius: width / 2
                color: Theme.accent
            }

            ThemedText {
                Layout.fillWidth: true
                text: TaskStore.failed ? (TaskStore.ready ? "Save failed" : "Load failed") : "Tasks"
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            ThemedText {
                text: TaskStore.completed + " / " + list.count
                color: Theme.muted
            }

        }

        ListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Constants.size2Xs
            model: TaskStore.tasks
            boundsBehavior: Flickable.StopAtBounds

            ThemedText {
                anchors.centerIn: parent
                visible: list.count === 0 && TaskStore.ready
                text: "No tasks yet"
                color: Theme.muted
            }

            Controls.ScrollBar.vertical: Controls.ScrollBar {
            }

            delegate: RowLayout {
                id: row

                required property int index
                required property string title
                required property bool done

                width: list.width - Constants.sizeXs
                spacing: Constants.sizeXs

                Rectangle {
                    implicitWidth: Constants.sizeLg
                    implicitHeight: width
                    radius: Constants.size2Xs
                    color: row.done ? Theme.accent : Theme.bgSecondary
                    border.color: row.done ? Theme.accent : Theme.muted

                    SvgIcon {
                        anchors.centerIn: parent
                        flat: true
                        visible: row.done
                        icon: "check"
                        iconColor: Theme.bg
                        iconSize: Constants.sizeMd
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: TaskStore.toggle(row.index)
                    }

                }

                ThemedText {
                    Layout.fillWidth: true
                    customSize: root.textSize
                    text: row.title
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    font.strikeout: row.done
                    color: row.done ? Theme.muted : Theme.fg

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: TaskStore.toggle(row.index)
                    }

                }

                SvgIconButton {
                    flat: true
                    icon: "trash"
                    iconSize: Constants.sizeMd
                    iconColor: Theme.muted
                    padding: Constants.sizeXs
                    onClicked: TaskStore.remove(row.index)
                }

            }

        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Constants.size2Xs

            Controls.TextField {
                id: body

                Layout.fillWidth: true
                Layout.minimumWidth: 0
                padding: Constants.sizeXs
                font.family: Constants.fontFamily
                font.pixelSize: Math.round(root.textSize * SettingsService.fontScale)
                color: Theme.fg
                placeholderText: "Add a task…"
                placeholderTextColor: Theme.muted
                onPressed: {
                    root.editing = true;
                    forceActiveFocus();
                }
                onAccepted: root.submit()
                Keys.onEscapePressed: root.finish()
                onActiveFocusChanged: {
                    if (!activeFocus)
                        root.finish();

                }

                background: Rectangle {
                    color: Theme.bgSecondary
                    radius: Constants.sizeXs
                    border.width: root.editing ? 1 : 0
                    border.color: Theme.accent
                }

            }

            SvgIconButton {
                icon: "plus"
                padding: Constants.sizeXs
                disabled: !body.text.trim()
                onClicked: root.submit()
            }

        }

    }

}
