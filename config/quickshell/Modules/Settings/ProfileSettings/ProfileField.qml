import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Modules.Settings.Components

ColumnLayout {
    id: root

    required property string label
    required property string source
    required property var choices
    required property string value
    required property string placeholder

    signal selected(string choice)
    signal edited(string value)

    Layout.fillWidth: true
    spacing: Constants.sizeXs

    SettingSegmented {
        label: root.label
        model: root.choices
        currentValue: root.source
        onActivated: (value) => {
            return root.selected(value);
        }
    }

    ThemedTextField {
        visible: root.source === "custom"
        showSubmitHint: false
        placeholderText: root.placeholder
        text: root.value
        textField.onTextEdited: root.edited(text)
    }

}
