import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components
import qs.Core.Services

SettingRowTemplate {
    id: root

    property var model: []
    property var currentValue

    signal activated(var value)

    ThemedSegmented {
        model: root.model
        currentValue: root.currentValue
        onActivated: (value) => {
            return root.activated(value);
        }
    }

}
