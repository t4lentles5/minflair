import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components
import qs.Core.Services

SettingRowTemplate {
    id: root

    property alias checked: settingSwitch.checked
    // Optional two-way binding to a service property. When both are set the
    // toggle shows the property value, writes user changes back to it, and
    // keeps following it when it changes elsewhere. Without it the binding
    // is dropped as soon as the user clicks, and the toggle stops tracking
    // the property.
    property var bindTarget: null
    property string bindProperty: ""

    signal toggled(bool checked)

    onCheckedChanged: {
        if (root.bindTarget !== null && root.bindProperty !== "") {
            let current = root.bindTarget[root.bindProperty];
            if (current !== root.checked)
                root.bindTarget[root.bindProperty] = root.checked;

        }
    }

    Binding {
        target: root
        property: "checked"
        value: root.bindTarget !== null && root.bindProperty !== "" ? root.bindTarget[root.bindProperty] : root.checked
        when: root.bindTarget !== null && root.bindProperty !== ""
    }

    Switch {
        id: settingSwitch

        hoverEnabled: true
        z: 10
        Layout.alignment: Qt.AlignVCenter
        opacity: root.enabled ? 1 : 0.5
        onToggled: root.toggled(checked)
        implicitWidth: Constants.size4Xl
        implicitHeight: Constants.sizeXl + 2

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }

        indicator: Rectangle {
            implicitWidth: Constants.size4Xl
            implicitHeight: Constants.sizeXl + 2
            radius: height / 2
            color: settingSwitch.checked ? Theme.accent : Theme.bgSecondary
            border.width: 1
            border.color: settingSwitch.checked ? Theme.accent : Theme.border

            Rectangle {
                id: knob

                property real travel: settingSwitch.visualPosition
                readonly property real inset: (parent.height - height) / 2

                x: inset + travel * (parent.width - width - 2 * inset)
                y: (parent.height - height) / 2
                width: height + (settingSwitch.pressed ? Constants.size2Xs : 0)
                height: Constants.sizeLg
                radius: height / 2
                color: settingSwitch.checked ? Theme.white : (Theme.isDark ? Theme.muted : Theme.white)
                scale: settingSwitch.enabled && settingSwitch.hovered && !settingSwitch.pressed ? Constants.controlHoverScale : 1
                layer.enabled: visible && !DisplayProfileService.gameModeActive

                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Theme.shadow
                    blurMax: (Constants.size3Xs + 1) * 2
                    shadowBlur: 1
                    shadowVerticalOffset: 1
                    shadowHorizontalOffset: 0
                }

                Behavior on width {
                    NumberAnimation {
                        duration: Constants.animUltraFast
                        easing.type: Easing.OutCubic
                    }

                }

                Behavior on travel {
                    enabled: !settingSwitch.pressed

                    NumberAnimation {
                        duration: Constants.animFast
                        easing.type: Easing.OutCubic
                    }

                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Constants.animFast
                        easing.type: Easing.OutCubic
                    }

                }

                Behavior on color {
                    ColorAnimation {
                        duration: Constants.animFast
                    }

                }

            }

            Behavior on color {
                ColorAnimation {
                    duration: Constants.animFast
                }

            }

            Behavior on border.color {
                ColorAnimation {
                    duration: Constants.animFast
                }

            }

        }

    }

}
