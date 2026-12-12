import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Services

Item {
    id: root

    required property bool sessionLocked
    property var notice: null
    readonly property bool canPresent: !sessionLocked && SettingsService.settingsLoaded
    readonly property var helper: ["python3", Quickshell.shellDir + "/Scripts/system/deployment_notice.py"]

    function refresh() {
        if (canPresent && notice === null)
            refreshTimer.restart();

    }

    function syncVisibility() {
        popup.isOpen = canPresent && notice !== null;
        refresh();
    }

    onCanPresentChanged: Qt.callLater(syncVisibility)
    Component.onCompleted: syncVisibility()

    IpcHandler {
        function refresh() {
            root.refresh();
        }

        function reload(): string {
            Qt.callLater(() => Quickshell.reload(false));
            return "scheduled";
        }

        target: "deploymentNotice"
    }

    Timer {
        id: refreshTimer

        interval: 150
        onTriggered: {
            if (!root.canPresent || root.notice !== null)
                return ;

            if (reader.running || dismiss.running)
                restart();
            else
                reader.running = true;
        }
    }

    Process {
        id: reader

        command: root.helper.concat(["pending"])
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                console.warn("Could not read the Minflair deployment notice.");
                return ;
            }
            try {
                const pending = JSON.parse(readerOutput.text);
                if (pending && root.canPresent) {
                    root.notice = pending;
                    popup.isOpen = true;
                }
            } catch (error) {
                console.warn("Invalid Minflair deployment notice:", error);
            }
        }

        stdout: StdioCollector {
            id: readerOutput
        }

    }

    Process {
        id: dismiss

        onExited: function(exitCode) {
            if (exitCode === 0)
                root.refresh();
            else
                console.warn("Could not dismiss the Minflair deployment notice.");
        }
    }

    AppWindow {
        id: popup

        windowTitle: "Minflair Deployment"
        implicitWidth: content.preferredWidth
        implicitHeight: content.preferredHeight
        minimumSize: Qt.size(implicitWidth, implicitHeight)
        maximumSize: minimumSize
        onWindowClosed: {
            if (root.canPresent && root.notice !== null) {
                dismiss.command = root.helper.concat(["dismiss", root.notice.id]);
                dismiss.running = true;
                root.notice = null;
            }
        }

        DeploymentNoticeContent {
            id: content

            Layout.fillWidth: true
            Layout.fillHeight: true
            notice: root.notice
            windowPadding: popup.contentPadding
            presented: popup.isOpen
            isNiri: CompositorService.isNiri
            animationsEnabled: CompositorService.shellAnimationsEnabled
            durationFactor: Constants.durationFactor
            surface: Theme.opaqueBg
            foreground: Theme.fg
            accent: Theme.accent
            accentComplementary: Theme.accentComplementary
            fontFamily: Constants.fontFamily
            fontScale: SettingsService.fontScale
            onDismissed: popup.isOpen = false
        }

    }

}
