import QtQuick
import Quickshell.Io

Item {
    id: root

    required property bool active
    required property list<string> command
    required property var pattern
    required property int fallbackInterval
    property int resyncInterval: 30000
    signal refresh()

    // Coalesce bursts of related signals without delaying a continuous stream.
    Process {
        id: monitor

        command: root.command
        running: root.active
        stdout: SplitParser {
            onRead: line => {
                if (!coalesce.running && root.pattern.test(line))
                    coalesce.start();
            }
        }
    }

    Timer {
        id: coalesce

        interval: 150
        onTriggered: {
            if (root.active)
                root.refresh();
        }
    }

    // Also cover missed signals, unsupported hardware and unavailable monitors.
    Timer {
        running: root.active
        triggeredOnStart: true
        interval: monitor.running ? root.resyncInterval : root.fallbackInterval
        repeat: true
        onTriggered: root.refresh()
    }
}
