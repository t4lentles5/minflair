import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Modules.Settings.Components

ColumnLayout {
    id: root

    required property DesktopCava targetCava

    signal edited(string key, var value)

    spacing: Constants.sizeSm

    RowLayout {
        Layout.fillWidth: true

        ThemedText {
            Layout.fillWidth: true
            text: "Colors"
        }

        ThemedButton {
            text: "Solid"
            primary: root.targetCava.solid
            onClicked: root.edited("solid", true)
        }

        ThemedButton {
            text: "Gradient"
            primary: !root.targetCava.solid
            onClicked: root.edited("solid", false)
        }

    }

    Repeater {
        model: root.targetCava.solid ? 1 : 2

        RowLayout {
            id: paletteRow

            required property int index
            readonly property string roleKey: index === 0 ? "startRole" : "endRole"

            Layout.fillWidth: true
            spacing: Constants.sizeXs

            ThemedText {
                Layout.fillWidth: true
                text: root.targetCava.solid ? "Color" : paletteRow.index === 0 ? "Left" : "Right"
            }

            Repeater {
                model: Object.keys(root.targetCava.palette)

                Controls.AbstractButton {
                    id: swatch

                    required property string modelData
                    readonly property bool selected: root.targetCava[paletteRow.roleKey] === modelData

                    implicitWidth: Constants.size3Xl
                    implicitHeight: implicitWidth
                    Accessible.name: text
                    Accessible.checkable: true
                    Accessible.checked: selected
                    text: ({
                        "accent": "Accent",
                        "accentComplementary": "Complementary",
                        "fg": "Foreground",
                        "opaqueBg": "Background"
                    })[modelData]
                    onClicked: root.edited(paletteRow.roleKey, modelData)

                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }

                    ThemedTooltip {
                        visible: swatch.hovered
                        text: swatch.text
                    }

                    background: Rectangle {
                        radius: width / 2
                        color: Theme.bgSecondary
                        border.color: swatch.selected ? Theme.accent : swatch.visualFocus || swatch.hovered ? Theme.fg : Theme.border
                        border.width: swatch.selected ? 2 : Constants.hairline

                        Rectangle {
                            anchors.centerIn: parent
                            width: Constants.size2Xl
                            height: width
                            radius: width / 2
                            color: root.targetCava.palette[swatch.modelData] ?? Theme.fg
                        }

                    }

                }

            }

        }

    }

    SettingSpinBox {
        label: "Maximum height"
        suffix: "px"
        from: 20
        to: 600
        stepSize: 10
        value: root.targetCava.maxHeight
        defaultValue: 150
        onMoved: (val) => {
            return root.edited("maxHeight", Math.round(val));
        }
    }

    SettingSpinBox {
        label: "Bar spacing"
        suffix: "px"
        to: 24
        value: root.targetCava.gap
        defaultValue: 4
        onMoved: (val) => {
            return root.edited("gap", Math.round(val));
        }
    }

    ThemedText {
        Layout.fillWidth: true
        visible: !root.targetCava.live
        text: "Sample bars are shown only in the editor while CAVA is inactive."
        wrapMode: Text.WordWrap
        opacity: Constants.secondaryTextOpacity
    }

}
