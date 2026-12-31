import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Services
pragma Singleton

Item {
    id: root

    property var cavaData: []
    property var targetLevels: []
    property bool settling: false
    property int consumerCount: 0
    readonly property bool playbackAllowed: !DisplayProfileService.gameModeActive && MprisService.isPlaying && SystemInfoService.powerProfile !== "power-saver"
    readonly property bool isCavaActive: playbackAllowed && consumerCount > 0

    // Follow the latest spectrum once per display frame. Attack is faster than
    // release so beats stay distinct while short gaps between samples soften.
    function advance(seconds) {
        const attack = 1 - Math.exp(-seconds / 0.022);
        const release = 1 - Math.exp(-seconds / 0.055);
        const next = [];
        let moving = false;
        for (let i = 0; i < targetLevels.length; ++i) {
            const target = targetLevels[i];
            const current = cavaData[i] ?? 0;
            const value = current + (target - current) * (target > current ? attack : release);
            if (Math.abs(target - value) < 0.1) {
                next.push(target);
            } else {
                next.push(value);
                moving = true;
            }
        }
        settling = moving;
        cavaData = next;
    }

    // A bar style switch may replace the last consumer during the transition.
    onPlaybackAllowedChanged: {
        if (!playbackAllowed)
            cavaProc.running = false;

    }
    onIsCavaActiveChanged: {
        retry.stop();
        idleStop.stop();
        if (isCavaActive)
            cavaProc.running = true;
        else if (playbackAllowed)
            idleStop.start();
    }

    FrameAnimation {
        running: root.isCavaActive && root.settling
        onTriggered: root.advance(frameTime)
    }

    Timer {
        id: idleStop

        interval: 500
        onTriggered: cavaProc.running = root.isCavaActive
    }

    Timer {
        id: retry

        interval: 1000
        onTriggered: cavaProc.running = root.isCavaActive
    }

    Process {
        id: cavaProc

        property string lastFrame: ""
        property string pendingFrame: ""

        // SplitParser can deliver several lines together after a busy UI turn.
        function publishLatest() {
            if (!pendingFrame || pendingFrame === lastFrame || !root.isCavaActive)
                return ;

            const parts = pendingFrame.split(";", 36);
            if (parts.length !== 36)
                return ;

            lastFrame = pendingFrame;
            const values = [];
            for (const part of parts) values.push(parseInt(part, 10) || 0)
            root.targetLevels = values;
            root.settling = Constants.durationFactor > 0;
            if (!root.settling)
                root.cavaData = values;

        }

        command: ["cava", "-p", Quickshell.shellDir + "/Modules/Music/cava.conf"]
        onRunningChanged: {
            if (!running) {
                pendingFrame = "";
                lastFrame = "";
                root.settling = false;
                root.targetLevels = [];
                root.cavaData = [];
                if (root.isCavaActive)
                    retry.restart();

            }
        }

        stdout: SplitParser {
            onRead: (data) => {
                cavaProc.pendingFrame = data.trim();
                Qt.callLater(cavaProc.publishLatest);
            }
        }

    }

}
