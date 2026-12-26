import QtQuick
import Quickshell.Io
import qs.Core
import qs.Core.Components
import qs.Core.Services

Row {
    id: root

    property real cpu: 0
    property real memory: 0
    property double previousTotal: 0
    property double previousIdle: 0
    spacing: Constants.size2Xs

    // Sample only aggregate Linux counters. The dashboard process monitor can stay asleep.
    FileView {
        id: cpuFile
        path: "/proc/stat"
        onLoaded: {
            const fields = text().split("\n", 1)[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const total = fields.reduce((sum, n) => sum + n, 0);
            const idle = fields[3] + fields[4];
            if (root.previousTotal && total > root.previousTotal)
                root.cpu = 100 * (1 - (idle - root.previousIdle) / (total - root.previousTotal));
            root.previousTotal = total;
            root.previousIdle = idle;
        }
    }

    FileView {
        id: memoryFile
        path: "/proc/meminfo"
        onLoaded: {
            const data = text();
            const total = Number(data.match(/MemTotal:\s+(\d+)/)?.[1]);
            const available = Number(data.match(/MemAvailable:\s+(\d+)/)?.[1]);
            if (total > 0 && available >= 0)
                root.memory = 100 * (1 - available / total);
        }
    }

    Timer {
        interval: SystemInfoService.performanceInterval
        running: root.visible
        repeat: true
        onTriggered: {
            cpuFile.reload();
            memoryFile.reload();
        }
    }

    component Meter: Rectangle {
        id: meter
        required property string label
        required property string glyph
        required property real value
        property bool audio: false
        width: Constants.barIndicatorHeight
        height: width
        radius: width / 2
        color: pointer.containsMouse ? Theme.bgHover : Theme.bgSecondary

        ProgressRing {
            anchors.fill: parent
            thickness: Constants.size3Xs
            progress: Math.max(0, Math.min(1, meter.value / 100))
            Behavior on progress {
                NumberAnimation { duration: Constants.animNormal; easing.type: Easing.OutCubic }
            }
        }

        SvgIcon {
            anchors.centerIn: parent
            icon: meter.glyph
            flat: true
            iconSize: meter.audio || meter.glyph === "battery" ? Constants.barPaddedIconSize : Constants.sizeLg
        }

        MouseArea {
            id: pointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: AppState.toggleWidget(meter.audio || meter.glyph === "battery" ? "controlCenter" : "dashboard")
            onWheel: event => {
                if (meter.audio)
                    AudioService.setOutputVolume(AudioService.outputVolume + Math.sign(event.angleDelta.y) * 5);
                else
                    event.accepted = false;
            }
        }

        ThemedTooltip {
            visible: pointer.containsMouse
            text: meter.label + "  " + Math.round(meter.value) + "%"
        }
    }

    Meter { label: "CPU"; glyph: "cpu"; value: root.cpu }
    Meter { label: "RAM"; glyph: "memory"; value: root.memory }
    Meter {
        visible: SystemInfoService.hasBattery
        label: "Battery"
        glyph: "battery"
        value: SystemInfoService.batteryLevel
    }
    Meter {
        visible: AudioService.hasOutput
        label: AudioService.outputMuted ? "Muted" : "Volume"
        glyph: AudioService.outputMuted ? "volume-off" : "volume"
        audio: true
        value: AudioService.outputMuted ? 0 : AudioService.outputVolume
    }
}
