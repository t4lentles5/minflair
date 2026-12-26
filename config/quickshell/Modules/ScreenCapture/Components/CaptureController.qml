import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core.Services

Item {
    id: root

    property string mode: "capture"
    readonly property string target: AppState.lastCaptureTarget
    property int delaySeconds: 0
    property bool audio: true
    property string phase: "ready"
    property string geometry: ""
    property int remaining: 0
    readonly property bool busy: RecorderService.busy
    readonly property bool finishing: RecorderService.niriState === "stopping"
    readonly property bool hidden: phase === "selecting" || phase === "dispatch" || phase === "closed"
    readonly property bool video: mode === "record"
    // Include the compositor delay after the last tick.
    readonly property bool pendingPhoto: !video && !settle.ocr && delaySeconds > 0 && (phase === "countdown" || phase === "dispatch")
    readonly property var targets: [{
        "value": "full",
        "icon": "monitor",
        "label": "Full screen (1)"
    }, {
        "value": "window",
        "icon": "window",
        "label": "Active window (2)"
    }, {
        "value": "area",
        "icon": "screenshot-area",
        "label": "Select area (3)"
    }]

    signal dismiss()

    function setMode(value) {
        if (phase !== "ready" || busy)
            return ;

        if (value === "record" && target === "window")
            setTarget("full");

        mode = value;
    }

    function setTarget(value) {
        if (phase === "ready" && !busy && !(video && value === "window"))
            AppState.lastCaptureTarget = value;

    }

    function stepTarget(step) {
        const available = targets.filter((item) => {
            return !video || item.value !== "window";
        });
        const index = available.findIndex((item) => {
            return item.value === target;
        });
        setTarget(available[(index + step + available.length) % available.length].value);
    }

    function cancel() {
        if (hidden || phase === "countdown")
            phase = "closed";

        countdown.stop();
        settle.stop();
        if (selector.running)
            selector.running = false;

    }

    function execute(ocr = false) {
        if (phase !== "ready" || finishing)
            return ;

        if (busy) {
            RecorderService.toggle();
            dismiss();
            return ;
        }
        if (ocr) {
            phase = "dispatch";
            settle.ocr = true;
            settle.start();
        } else if (target === "area") {
            phase = "selecting";
            settle.start();
        } else {
            beginDelay();
        }
    }

    function beginDelay() {
        remaining = delaySeconds;
        phase = remaining ? "countdown" : "dispatch";
        if (remaining)
            countdown.start();
        else
            settle.start();
    }

    Process {
        id: selector

        // slurp reads predefined regions from stdin when it receives a pipe.
        command: ["sh", "-c", "exec slurp -d -f '%x,%y %wx%h' </dev/null"]

        stdout: StdioCollector {
            onStreamFinished: {
                if (root.phase !== "selecting")
                    return ;

                const region = text.trim();
                if (!/^-?\d+,-?\d+ [1-9]\d*x[1-9]\d*$/.test(region)) {
                    root.dismiss();
                    return ;
                }
                root.geometry = region;
                root.beginDelay();
            }
        }

    }

    Timer {
        id: countdown

        interval: 1000
        repeat: true
        onTriggered: {
            if (--root.remaining === 0) {
                stop();
                root.phase = "dispatch";
                settle.start();
            }
        }
    }

    // Allow the compositor to remove the overlay before starting a capture.
    Timer {
        id: settle

        property bool ocr: false

        interval: 100
        onTriggered: {
            if (root.phase === "selecting") {
                selector.running = true;
                return ;
            }
            if (root.phase !== "dispatch" || root.busy) {
                root.dismiss();
                return ;
            }
            const region = root.target === "area";
            if (root.video && !ocr) {
                const args = root.audio ? ["-s"] : [];
                if (region)
                    args.push("-g", root.geometry);

                RecorderService.toggle(args);
            } else {
                const args = ["bash", Quickshell.shellDir + "/Modules/ScreenCapture/scripts/screenshot.sh"];
                if (region && !ocr)
                    args.push("region", root.geometry);
                else
                    args.push(ocr ? "ocr" : root.target);
                Quickshell.execDetached(args);
            }
            root.dismiss();
        }
    }

}
