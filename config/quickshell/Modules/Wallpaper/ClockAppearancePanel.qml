import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Settings.Components

ColumnLayout {
    id: root

    required property DesktopClock targetClock
    readonly property var families: ["System default"].concat(Qt.fontFamilies())
    readonly property bool choosingOption: fontPicker.popupVisible || alignmentPicker.popupVisible || datePicker.popupVisible
    readonly property var layouts: [{
        "name": "Time only",
        "settings": {
            "showSeconds": false,
            "showPeriod": false,
            "showWeekday": false,
            "showDate": false,
            "showYear": false,
            "dateAbove": false,
            "alignment": "Center"
        }
    }, {
        "name": "Classic",
        "settings": {
            "showSeconds": false,
            "showPeriod": true,
            "showWeekday": true,
            "showDate": true,
            "showYear": false,
            "dateAbove": false,
            "alignment": "Center"
        }
    }, {
        "name": "Weekday",
        "settings": {
            "showSeconds": false,
            "showPeriod": true,
            "showWeekday": true,
            "showDate": false,
            "showYear": false,
            "dateAbove": true,
            "alignment": "Left"
        }
    }, {
        "name": "Full",
        "settings": {
            "showSeconds": true,
            "showPeriod": true,
            "showWeekday": true,
            "showDate": true,
            "showYear": true,
            "dateAbove": false,
            "alignment": "Right"
        }
    }]
    readonly property int selectorWidth: 224

    signal layoutPicked(var settings)
    signal edited(string key, var value)

    spacing: Constants.sizeSm

    ThemedText {
        text: "Layout"
        customSize: Constants.sizeMd
        font.weight: Font.DemiBold
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        rowSpacing: Constants.sizeXs
        columnSpacing: Constants.sizeXs

        Repeater {
            model: root.layouts

            WidgetPreviewCard {
                id: layoutCard

                required property var modelData

                text: modelData.name
                previewHeight: Constants.size5Xl + Constants.sizeSm
                selected: Object.keys(modelData.settings).every((key) => {
                    return (key === "showPeriod" && SettingsService.clock24h) || root.targetClock[key] === modelData.settings[key];
                })
                onClicked: root.layoutPicked(modelData.settings)

                contentItem: Item {
                    DesktopClock {
                        anchors.fill: parent
                        output: root.targetClock.output
                        position: null
                        appearance: Object.assign({
                        }, layoutCard.modelData.settings, {
                            "family": root.targetClock.family,
                            "showBackground": false,
                            "scheme": "Mono"
                        })
                    }

                }

            }

        }

    }

    ThemedSelect {
        id: alignmentPicker

        comboWidth: root.selectorWidth
        label: "Alignment"
        inlinePopup: true
        model: ["Left", "Center", "Right"]
        currentIndex: model.indexOf(root.targetClock.alignment)
        onActivated: (index) => {
            return root.edited("alignment", model[index]);
        }
    }

    ThemedSelect {
        id: datePicker

        comboWidth: root.selectorWidth
        visible: root.targetClock.hasDate
        label: "Date position"
        inlinePopup: true
        model: ["Above", "Below"]
        currentIndex: root.targetClock.dateAbove ? 0 : 1
        onActivated: (index) => {
            return root.edited("dateAbove", index === 0);
        }
    }

    ThemedSelect {
        id: fontPicker

        comboWidth: root.selectorWidth
        label: "Font"
        searchable: true
        inlinePopup: true
        model: root.families
        currentIndex: Math.max(0, root.families.indexOf(root.targetClock.appearance.family))
        onActivated: (index) => {
            return root.edited("family", index > 0 ? root.families[index] : "");
        }
    }

    RowLayout {
        Layout.fillWidth: true

        ThemedText {
            Layout.fillWidth: true
            text: "Color scheme"
            customSize: Constants.sizeMd
            font.weight: Font.DemiBold
        }

        ThemedButton {
            text: "Swap FG / BG"
            primary: root.targetClock.swapColors
            onClicked: root.edited("swapColors", !root.targetClock.swapColors)
        }

    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        rowSpacing: Constants.sizeXs
        columnSpacing: Constants.sizeXs

        Repeater {
            model: Object.keys(root.targetClock.schemes).concat(root.targetClock.hasCustomColors ? ["Custom"] : [])

            WidgetPreviewCard {
                id: sample

                required property string modelData

                text: modelData
                selected: root.targetClock.scheme === modelData
                inverted: root.targetClock.swapColors
                onClicked: root.edited("scheme", modelData)

                contentItem: Item {
                    DesktopClock {
                        anchors.fill: parent
                        output: root.targetClock.output
                        position: null
                        appearance: Object.assign({
                        }, root.targetClock.appearance, {
                            "showBackground": false,
                            "scheme": sample.modelData
                        })
                    }

                }

            }

        }

    }

    Repeater {
        model: [{
            "label": "Seconds",
            "option": "showSeconds"
        }, {
            "label": "AM / PM",
            "option": "showPeriod"
        }, {
            "label": "Weekday",
            "option": "showWeekday"
        }, {
            "label": "Date",
            "option": "showDate"
        }, {
            "label": "Year",
            "option": "showYear"
        }]

        SettingToggle {
            id: partToggle

            required property var modelData

            visible: modelData.option !== "showPeriod" || !SettingsService.clock24h
            label: modelData.label
            onToggled: (checked) => {
                return root.edited(modelData.option, checked);
            }

            Binding {
                target: partToggle
                property: "checked"
                value: root.targetClock[partToggle.modelData.option]
            }

        }

    }

}
