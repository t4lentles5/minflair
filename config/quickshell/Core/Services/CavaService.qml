import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core.Services
pragma Singleton

Item {
    id: root

    property var cavaData: []
    property int consumerCount: 0
    readonly property bool isCavaActive: !DisplayProfileService.gameModeActive && consumerCount > 0 && MprisService.isPlaying && SystemInfoService.powerProfile !== "power-saver"

    onIsCavaActiveChanged: {
        retry.stop();
        cavaProc.running = isCavaActive;
    }

    Timer {
        id: retry

        interval: 1000
        onTriggered: cavaProc.running = root.isCavaActive
    }

    Process {
        id: cavaProc

        property string lastFrame: ""

        command: ["cava", "-p", Quickshell.shellDir + "/Modules/Music/cava.conf"]
        onRunningChanged: {
            if (!running) {
                lastFrame = "";
                root.cavaData = [];
                if (root.isCavaActive)
                    retry.restart();

            }
        }

        stdout: SplitParser {
            onRead: (data) => {
                let trimmed = data.trim();
                if (!trimmed || trimmed === cavaProc.lastFrame)
                    return ;

                cavaProc.lastFrame = trimmed;
                let parts = trimmed.split(";");
                let vals = [];
                for (let i = 0; i < 36 && i < parts.length; i++) {
                    let val = parseInt(parts[i]);
                    vals.push(isNaN(val) ? 0 : val);
                }
                if (vals.length > 0)
                    root.cavaData = vals;

            }
        }

    }

}
