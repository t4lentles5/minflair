import QtQuick
import qs.Core.Services

ThemedSlider {
    id: root

    property bool input: false

    enabled: input ? AudioService.hasPhysicalMic : AudioService.hasOutput
    isMuted: input ? AudioService.micMuted : AudioService.outputMuted
    value: input ? AudioService.micVolume : AudioService.outputVolume
    icon: input ? (isMuted ? "microphone-off" : "microphone") : (isMuted || value === 0 ? "volume-off" : "volume")
    onMoved: (val) => {
        if (input)
            AudioService.setMicVolume(val);
        else
            AudioService.setOutputVolume(val);
    }
    onIconClicked: {
        if (input)
            AudioService.setMicMuted(!isMuted);
        else
            AudioService.setOutputMuted(!isMuted);
    }
}
