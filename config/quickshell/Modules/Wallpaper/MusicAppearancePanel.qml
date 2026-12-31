import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Modules.Settings.Components

ColumnLayout {
    id: root

    required property DesktopMusic targetMusic

    signal layoutPicked(bool compact)
    signal edited(string key, var value)

    spacing: Constants.sizeSm

    ThemedText {
        text: "Layout"
        customSize: Constants.sizeMd
        font.weight: Font.DemiBold
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Constants.sizeXs

        Repeater {
            model: [false, true]

            WidgetPreviewCard {
                id: card

                required property bool modelData

                text: modelData ? "Compact" : "With cover"
                previewHeight: Constants.size5Xl + Constants.sizeSm
                selected: root.targetMusic.compact === modelData
                onClicked: root.layoutPicked(modelData)

                contentItem: Item {
                    Row {
                        anchors.centerIn: parent
                        spacing: Constants.sizeSm

                        Rectangle {
                            visible: !card.modelData
                            width: Constants.size3Xl
                            height: width
                            radius: Constants.sizeXs
                            color: Theme.bgTertiary

                            SvgIcon {
                                anchors.centerIn: parent
                                flat: true
                                icon: "music"
                                iconColor: Theme.accent
                                iconSize: Constants.sizeMd
                            }

                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Constants.sizeXs

                            Rectangle {
                                width: controls.width
                                height: Constants.size2Xs
                                radius: height / 2
                                color: Theme.muted
                            }

                            Row {
                                id: controls

                                spacing: Constants.sizeXs

                                Repeater {
                                    model: ["player-previous", "player-play", "player-next"]

                                    SvgIcon {
                                        required property string modelData

                                        flat: true
                                        icon: modelData
                                        iconSize: Constants.sizeSm
                                        iconColor: icon === "player-play" ? Theme.accent : Theme.fg
                                    }

                                }

                            }

                        }

                    }

                }

            }

        }

    }

    Repeater {
        model: [{
            "label": "Artist",
            "option": "showArtist"
        }, {
            "label": "Progress bar",
            "option": "showProgress"
        }]

        SettingToggle {
            id: toggle

            required property var modelData

            label: modelData.label
            onToggled: (checked) => {
                return root.edited(modelData.option, checked);
            }

            Binding {
                target: toggle
                property: "checked"
                value: root.targetMusic[toggle.modelData.option]
            }

        }

    }

}
