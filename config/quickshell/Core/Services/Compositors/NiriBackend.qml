import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core.Services

Item {
    id: root

    property var workspaces: []
    property var keyboardLayoutNames: []
    property var pinnedWindows: ({})
    property var pendingMoves: ({})

    function workspacesForOutput(output) {
        const outputName = output || workspaces.find(workspace => workspace.is_focused)?.output;
        return workspaces.filter(workspace => workspace.output === outputName)
            .sort((left, right) => left.idx - right.idx)
            .map(workspace => ({
                id: workspace.id,
                position: workspace.idx,
                hasWindows: workspace.active_window_id != null
            }));
    }

    function activeWorkspaceForOutput(output) {
        const outputName = output || workspaces.find(workspace => workspace.is_focused)?.output;
        return workspaces.find(workspace => workspace.output === outputName && workspace.is_active)?.id ?? null;
    }

    function focusWorkspace(id) {
        if (!workspaces.some(workspace => workspace.id === id))
            return;

        // niri msg's focus-workspace CLI accepts only an index or a name in 26.04.
        const request = { Action: { FocusWorkspace: { reference: { Id: id } } } };
        Quickshell.execDetached([
            "sh", "-c", 'printf "%s\\n" "$1" | socat -T 2 - "UNIX-CONNECT:$NIRI_SOCKET" >/dev/null',
            "niri-focus-workspace", JSON.stringify(request)
        ]);
    }

    function launchShell(command) {
        Quickshell.execDetached(["niri", "msg", "action", "spawn", "--", "sh", "-c", command]);
    }

    function togglePinnedWindow() {
        const workspace = workspaces.find(entry => entry.is_focused);
        const windowId = workspace?.active_window_id;
        if (!windowId || !workspace.output || workspace.name === "minflair-scratchpad")
            return;

        if (pinnedWindows[windowId]) {
            delete pinnedWindows[windowId];
            delete pendingMoves[windowId];
            return;
        }

        pinnedWindows[windowId] = workspace.output;
        Quickshell.execDetached(["niri", "msg", "action", "move-window-to-floating", "--id", String(windowId)]);
    }

    function followWorkspace(workspace) {
        if (workspace.name === "minflair-scratchpad")
            return;
        for (const [id, output] of Object.entries(pinnedWindows)) {
            if (output === workspace.output)
                pendingMoves[id] = workspace.id;
        }
        sendPendingMoves();
    }

    function sendPendingMoves() {
        if (pinMove.running)
            return;
        const requests = Object.entries(pendingMoves).map(([id, workspace]) => JSON.stringify({
            Action: { MoveWindowToWorkspace: { window_id: Number(id), reference: { Id: workspace }, focus: false } }
        }));
        pendingMoves = {};
        if (!requests.length)
            return;
        pinMove.command = ["sh", "-c", 'for request do printf "%s\\n" "$request" | socat -T 2 - "UNIX-CONNECT:$NIRI_SOCKET" >/dev/null; done',
            "niri-move-pinned", ...requests];
        pinMove.running = true;
    }

    function handleEvent(line) {
        let event;
        try {
            event = JSON.parse(line);
        } catch (error) {
            console.warn("Invalid Niri IPC event:", error.message);
            return;
        }

        if (event.WorkspacesChanged) {
            const previous = workspaces;
            workspaces = event.WorkspacesChanged.workspaces;
            for (const workspace of workspaces) {
                if (workspace.is_active && !previous.some(entry => entry.is_active && entry.id === workspace.id))
                    followWorkspace(workspace);
            }
        } else if (event.WorkspaceActivated) {
            const activation = event.WorkspaceActivated;
            const workspace = workspaces.find(entry => entry.id === activation.id);
            if (!workspace)
                return;

            workspaces = workspaces.map(entry => Object.assign({}, entry, {
                is_active: entry.output === workspace.output ? entry.id === activation.id : entry.is_active,
                is_focused: activation.focused ? entry.id === activation.id : entry.is_focused
            }));
            followWorkspace(workspace);
        } else if (event.WorkspaceActiveWindowChanged) {
            const change = event.WorkspaceActiveWindowChanged;
            workspaces = workspaces.map(entry => entry.id === change.workspace_id
                ? Object.assign({}, entry, { active_window_id: change.active_window_id })
                : entry);
        } else if (event.KeyboardLayoutsChanged) {
            keyboardLayoutNames = event.KeyboardLayoutsChanged.keyboard_layouts.names;
        } else if (event.KeyboardLayoutSwitched) {
            const name = keyboardLayoutNames[event.KeyboardLayoutSwitched.idx];
            if (name)
                OsdService.displayMessage("Keyboard", name, "keyboard", true);
        } else if (event.WindowClosed) {
            delete pinnedWindows[event.WindowClosed.id];
            delete pendingMoves[event.WindowClosed.id];
        } else if (event.WindowOpenedOrChanged) {
            const window = event.WindowOpenedOrChanged.window;
            if (!window.is_floating || workspaces.some(entry => entry.id === window.workspace_id
                && entry.name === "minflair-scratchpad")) {
                delete pinnedWindows[window.id];
                delete pendingMoves[window.id];
            }
        }
    }

    Process {
        command: ["python3", Quickshell.shellDir + "/Scripts/system/niri_settings.py", "--migrate"]
        running: true
        stderr: SplitParser {
            onRead: line => console.warn("Niri settings migration:", line)
        }
    }

    Process {
        id: pinMove
        onExited: Qt.callLater(root.sendPendingMoves)
    }

    Process {
        command: ["python3", Quickshell.shellDir + "/Scripts/system/watch_keyboard_leds.py"]
        running: true

        stdout: SplitParser {
            onRead: line => {
                const state = JSON.parse(line);
                const caps = state.name === "capslock";
                const icon = caps ? (state.active ? "caps-lock-filled" : "caps-lock") : "lock";
                OsdService.displayMessage(caps ? "Caps Lock" : "Num Lock",
                    state.active ? "ON" : "OFF", icon, state.active);
            }
        }
    }

    Process {
        id: eventStream

        command: ["niri", "msg", "--json", "event-stream"]
        running: true

        stdout: SplitParser {
            onRead: line => root.handleEvent(line)
        }

        onExited: {
            // Niri sends a fresh WorkspacesChanged snapshot on every connection.
            root.workspaces = [];
            root.keyboardLayoutNames = [];
            root.pinnedWindows = {};
            root.pendingMoves = {};
            reconnect.restart();
        }
    }

    Timer {
        id: reconnect

        interval: 1000
        onTriggered: eventStream.running = true
    }
}
