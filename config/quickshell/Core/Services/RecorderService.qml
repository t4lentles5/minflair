import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    property bool running: false
    property string niriState: "idle"
    readonly property bool pending: CompositorService.isNiri && (niriState === "starting" || niriState === "stopping")
    readonly property bool busy: running || pending
    readonly property bool counting: running && !pending
    readonly property var niriCommand: ["python3", Quickshell.shellDir + "/Modules/ScreenCapture/scripts/record_niri.py"]
    property int durationInSeconds: 0

    function formattedTime() {
        let m = Math.floor(durationInSeconds / 60);
        let s = durationInSeconds % 60;
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    function toggle(args) {
        if (args === undefined)
            args = [];

        if (CompositorService.isNiri) {
            if (niriState === "stopping")
                return ;

            if (niriState !== "idle") {
                Quickshell.execDetached(niriCommand.concat("stop"));
                niriState = "stopping";
            } else {
                const geometryIndex = args.indexOf("-g");
                let cmd = niriCommand.concat(args.includes("-r") || geometryIndex >= 0 ? "area" : "full");
                if (geometryIndex >= 0)
                    cmd.push("--geometry", args[geometryIndex + 1]);

                if (args.includes("-s"))
                    cmd.push("--audio");

                Quickshell.execDetached(cmd);
                niriState = "starting";
            }
        } else {
            let cmd = [Quickshell.shellDir + "/Modules/ScreenCapture/scripts/record.sh"].concat(args);
            Quickshell.execDetached(cmd);
        }
        checkDelay.restart();
    }

    function checkRecording() {
        const checker = CompositorService.isNiri ? niriCheck : checkProc;
        if (!checker.running)
            checker.running = true;

    }

    onRunningChanged: {
        if (!running) {
            durationInSeconds = 0;
            durationTimer.stop();
        } else {
            durationInSeconds = 0;
            durationTimer.start();
        }
    }

    IpcHandler {
        target: "recorder"

        function refresh(): void {
            checkDelay.restart();
        }
    }

    Timer {
        id: durationTimer

        interval: 1000
        repeat: true
        onTriggered: root.durationInSeconds++
    }

    Timer {
        id: checkTimer

        // Helpers signal transitions. Recheck for crashes or external recorders.
        // Niri recordings are session-local and notify us over IPC.
        interval: root.pending ? 2000 : root.running ? 5000 : CompositorService.isNiri ? 120000 : 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!checkDelay.running)
                root.checkRecording();
        }
    }

    Timer {
        id: checkDelay

        interval: 300
        repeat: false
        onTriggered: root.checkRecording()
    }

    Process {
        id: checkProc

        command: ["pidof", "wf-recorder"]
        onExited: (code) => {
            root.running = (code === 0);
        }
    }

    Process {
        id: niriCheck

        command: root.niriCommand.concat("status")
        onExited: (code) => {
            const state = code === 0 ? niriStatus.text.trim() : "idle";
            // Ignore an idle reply from a poll started before the helper bound its socket.
            if (root.pending && checkDelay.running && (!state || state === "idle"))
                return;
            root.niriState = state || "idle";
            if (state !== "stopping")
                root.running = state === "recording";

        }

        stdout: StdioCollector {
            id: niriStatus
        }

    }

}
