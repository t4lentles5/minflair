import QtQuick
import Quickshell

Item {
    readonly property bool focusedWorkspaceHasFullscreen: false

    // The next integration step will populate these from the IPC event stream.
    function workspacesForOutput(output) {
        return [];
    }

    function activeWorkspaceForOutput(output) {
        return null;
    }

    function focusWorkspace(id) {
    }

    function launchShell(command) {
        Quickshell.execDetached(["niri", "msg", "action", "spawn", "--", "sh", "-c", command]);
    }

}
