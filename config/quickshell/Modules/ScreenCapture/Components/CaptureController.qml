import QtQuick
import Quickshell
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
    }

    function execute(ocr = false) {
        if (phase !== "ready" || finishing)
            return ;

        if (busy) {
            RecorderService.toggle();
            dismiss();
            return ;
        }
        settle.ocr = ocr;
        if (ocr || target === "area")
            phase = "selecting";
        else
            beginDelay();
    }

    function beginDelay() {
        remaining = settle.ocr ? 0 : delaySeconds;
        phase = remaining ? "countdown" : "dispatch";
        if (remaining)
            countdown.start();
        else
            settle.start();
    }

    Variants {
        model: root.phase === "selecting" ? Quickshell.screens : []

        delegate: AreaSelector {
            onCancelled: root.dismiss()
            onSelected: (geometry) => {
                root.geometry = geometry;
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
                if (ocr || region)
                    args.push(ocr ? "ocr" : "region", root.geometry);
                else
                    args.push(root.target);
                Quickshell.execDetached(args);
            }
            root.dismiss();
        }
    }

}
