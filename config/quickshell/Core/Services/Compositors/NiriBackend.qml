import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Core.Services

Item {
    id: root

    readonly property var activeToplevel: ToplevelManager.activeToplevel
    readonly property bool focusedWorkspaceHasFullscreen: !!activeToplevel?.activated && !!activeToplevel?.fullscreen
    property var workspaces: []

    function fullscreenOnOutput(output) {
        if (!focusedWorkspaceHasFullscreen)
            return false;
        const screens = activeToplevel.screens;
        return screens.length > 0
            ? screens.some(screen => screen.name === output)
            : workspaces.find(workspace => workspace.is_focused)?.output === output;
    }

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

    function handleEvent(line) {
        let event;
        try {
            event = JSON.parse(line);
        } catch (error) {
            console.warn("Invalid Niri IPC event:", error.message);
            return;
        }

        if (event.WorkspacesChanged) {
            workspaces = event.WorkspacesChanged.workspaces;
        } else if (event.WorkspaceActivated) {
            const activation = event.WorkspaceActivated;
            const workspace = workspaces.find(entry => entry.id === activation.id);
            if (!workspace)
                return;

            workspaces = workspaces.map(entry => Object.assign({}, entry, {
                is_active: entry.output === workspace.output ? entry.id === activation.id : entry.is_active,
                is_focused: activation.focused ? entry.id === activation.id : entry.is_focused
            }));
        } else if (event.WorkspaceActiveWindowChanged) {
            const change = event.WorkspaceActiveWindowChanged;
            workspaces = workspaces.map(entry => entry.id === change.workspace_id
                ? Object.assign({}, entry, { active_window_id: change.active_window_id })
                : entry);
        }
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
            reconnect.restart();
        }
    }

    Timer {
        id: reconnect

        interval: 1000
        onTriggered: eventStream.running = true
    }
}
