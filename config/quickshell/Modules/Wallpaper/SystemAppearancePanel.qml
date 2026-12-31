import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Modules.Settings.Components

ColumnLayout {
    id: root

    required property DesktopSystem targetSystem

    signal edited(string key, var value)

    spacing: Constants.sizeSm

    RowLayout {
        Layout.fillWidth: true
        spacing: Constants.sizeXs

        WidgetPreviewCard {
            text: "Rings"
            selected: !root.targetSystem.bars
            onClicked: root.edited("bars", false)

            contentItem: Item {
                ProgressRing {
                    anchors.centerIn: parent
                    diameter: Constants.size2Xl
                    thickness: Constants.size2Xs
                    start: 145
                    sweep: 250
                    progress: 0.7
                    endColor: Theme.accentComplementary
                }

            }

        }

        WidgetPreviewCard {
            text: "Bars"
            selected: root.targetSystem.bars
            onClicked: root.edited("bars", true)

            contentItem: Item {
                Column {
                    anchors.centerIn: parent
                    spacing: Constants.size2Xs

                    Repeater {
                        model: [0.65, 0.9, 0.4]

                        Rectangle {
                            required property real modelData

                            width: Constants.size5Xl
                            height: Constants.size2Xs
                            radius: height / 2
                            color: Theme.bgSelected

                            Rectangle {
                                width: parent.width * parent.modelData
                                height: parent.height
                                radius: parent.radius
                                color: Theme.accent
                            }

                        }

                    }

                }

            }

        }

    }

    Repeater {
        model: [{
            "label": "GPU",
            "option": "showGpu"
        }, {
            "label": "Disk",
            "option": "showDisk"
        }, {
            "label": "Temperatures and capacity",
            "option": "showDetails"
        }, {
            "label": "Scale marks",
            "option": "showTicks"
        }]

        SettingToggle {
            id: toggle

            required property var modelData

            visible: modelData.option !== "showTicks" || !root.targetSystem.bars
            label: modelData.label
            onToggled: (checked) => {
                return root.edited(modelData.option, checked);
            }

            Binding {
                target: toggle
                property: "checked"
                value: root.targetSystem[toggle.modelData.option]
            }

        }

    }

}
