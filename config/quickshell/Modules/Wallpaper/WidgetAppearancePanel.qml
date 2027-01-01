import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Modules.Settings.Components

Rectangle {
    id: root

    required property string title
    required property DesktopWidgetFrame targetWidget
    required property Component controls
    readonly property bool choosingOption: fields.item?.choosingOption ?? false

    signal edited(string key, var value)
    signal browseWidgets()
    signal removeWidget()
    signal resetRequested()
    signal canceled()
    signal accepted()

    // TextInput commits on Enter before the event bubbles up to the editor.
    Keys.onReturnPressed: (event) => {
        return event.accepted = true;
    }
    Keys.onEnterPressed: (event) => {
        return event.accepted = true;
    }
    width: 416
    height: form.implicitHeight + 2 * Constants.sizeLg
    radius: Constants.size2Xl
    color: Theme.bg

    // Keep clicks on labels and gaps from reaching the desktop underneath.
    MouseArea {
        anchors.fill: parent
    }

    ColumnLayout {
        id: form

        anchors.fill: parent
        anchors.margins: Constants.sizeLg
        spacing: Constants.sizeSm

        RowLayout {
            Layout.fillWidth: true

            ThemedButton {
                icon: "chevron-left"
                text: "Widgets"
                onClicked: root.browseWidgets()
            }

            ThemedText {
                Layout.fillWidth: true
                text: root.title
                horizontalAlignment: Text.AlignHCenter
                font.weight: Font.DemiBold
                customSize: Constants.sizeLg
            }

            ThemedButton {
                text: "Remove"
                onClicked: root.removeWidget()
            }

        }

        Loader {
            id: fields
            visible: item !== null
            Layout.fillWidth: true
            sourceComponent: root.controls
        }

        SettingToggle {
            id: backgroundToggle

            visible: root.targetWidget !== null
            label: "Background"
            onToggled: (checked) => {
                return root.edited("showBackground", checked);
            }

            Binding {
                target: backgroundToggle
                property: "checked"
                value: root.targetWidget?.showBackground ?? false
            }

        }

        SettingSpinBox {
            visible: root.targetWidget?.showBackground ?? false
            label: "Corner radius"
            suffix: "px"
            from: 0
            to: 80
            value: root.targetWidget?.rounding ?? 0
            defaultValue: value
            onMoved: (val) => {
                return root.edited("radius", Math.round(val));
            }
        }

        ThemedText {
            Layout.fillWidth: true
            visible: root.targetWidget !== null
            text: "Drag the widget to move it or an edge to resize it. Hold Shift to disable snapping."
            wrapMode: Text.WordWrap
            opacity: Constants.secondaryTextOpacity
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Constants.sizeXs

            ThemedButton {
                text: "Reset"
                onClicked: root.resetRequested()
            }

            Item {
                Layout.fillWidth: true
            }

            ThemedButton {
                text: "Cancel"
                onClicked: root.canceled()
            }

            ThemedButton {
                text: "Done"
                primary: true
                onClicked: root.accepted()
            }

        }

    }

}
