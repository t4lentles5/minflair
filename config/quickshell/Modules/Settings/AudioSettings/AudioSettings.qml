import "Components"
import QtQuick
import qs.Core.Components

AppContainer {
    AudioDeviceSection {
        input: false
    }

    AudioDeviceSection {
        input: true
    }

    AudioMixer {
    }

}
