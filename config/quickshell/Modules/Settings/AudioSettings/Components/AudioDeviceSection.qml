import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

AppGroup {
    id: root

    required property bool input
    readonly property var devices: input ? AudioService.inputs : AudioService.outputs
    readonly property var activeDevice: input ? AudioService.source : AudioService.sink

    title: input ? "Input" : "Output"
    icon: input ? "microphone" : "volume"
    showDividers: false
    contentSpacing: Constants.sizeSm

    ThemedSelect {
        label: root.input ? "Input device" : "Output device"
        comboWidth: Math.min(360, Math.round(width * 0.62))
        model: root.devices.map((node) => {
            return node.description || node.nickname || node.name;
        })
        currentIndex: root.devices.indexOf(root.activeDevice)
        enabled: root.devices.length > 0
        fallbackText: enabled ? "Select device" : "Unavailable"
        onActivated: (index) => {
            return AudioService.selectDevice(root.input, root.devices[index]);
        }
    }

    AudioVolumeSlider {
        variant: ThemedSlider.Circular
        input: root.input
        visible: enabled
    }

    ThemedText {
        visible: root.input ? !AudioService.hasPhysicalMic : !AudioService.hasOutput
        text: root.input ? "No microphone available" : "No audio output available"
        color: Theme.muted
    }

}
