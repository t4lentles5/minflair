import QtQuick
import Quickshell.Hyprland

Item {
    signal rawEvent(var event)

    property bool cacheBarBlur: false
    onCacheBarBlurChanged: syncBarBlur()
    // A rule enabled by the previous shell instance survives a QML reload.
    Component.onCompleted: syncBarBlur()

    function syncBarBlur() {
        if (!Hyprland.usingLua)
            return;

        // The shell and compositor configs can be updated independently.
        Hyprland.dispatch("function() if MinflairBarCache then MinflairBarCache:set_enabled("
            + (cacheBarBlur ? "true" : "false") + ") end end");
    }

    readonly property bool focusedWorkspaceHasFullscreen: Hyprland.focusedWorkspace ? Boolean(Hyprland.focusedWorkspace.hasFullscreen) : false
    readonly property var workspaces: {
        const byId = new Map();
        for (const workspace of Hyprland.workspaces.values) {
            if (workspace && workspace.id > 0) {
                byId.set(workspace.id, {
                    id: workspace.id,
                    position: workspace.id,
                    hasWindows: (workspace.toplevels?.values.length ?? 0) > 0
                });
            }
        }
        for (const window of Hyprland.toplevels.values) {
            const id = window?.workspace?.id;
            if (id > 0)
                byId.set(id, { id: id, position: id, hasWindows: true });
        }
        return Array.from(byId.values());
    }

    function monitorForOutput(output) {
        if (!output)
            return null;

        return Hyprland.monitors.values.find(monitor => monitor && monitor.name === output) ?? null;
    }

    // Every screen displays the global workspace numbers, but highlights the
    // workspace that is active on that output.
    function workspacesForOutput(output) {
        return workspaces;
    }

    function activeWorkspaceForOutput(output) {
        const monitor = monitorForOutput(output);
        if (monitor?.activeWorkspace)
            return monitor.activeWorkspace.id;

        return Hyprland.focusedWorkspace?.id ?? 1;
    }

    // Per-output fullscreen state (not the globally focused monitor).
    function workspaceHasFullscreenForOutput(output) {
        const monitor = monitorForOutput(output);
        return !!(monitor?.activeWorkspace?.hasFullscreen);
    }

    function focusWorkspace(id) {
        Hyprland.dispatch("hl.dsp.focus({workspace=" + id + "})");
    }

    function launchShell(command) {
        const request = Hyprland.usingLua ? "hl.dsp.exec_cmd(" + JSON.stringify(command) + ")" : "exec " + command;
        Hyprland.dispatch(request);
    }

    Connections {
        target: Hyprland

        function onUsingLuaChanged() {
            syncBarBlur();
        }

        function onRawEvent(event) {
            if (event.name === "configreloaded" && cacheBarBlur)
                syncBarBlur();
            rawEvent(event);
            if (["openwindow", "closewindow", "movewindowv2", "createworkspacev2", "destroyworkspacev2"].includes(event.name))
                refreshDebounce.restart();
        }
    }

    Timer {
        id: refreshDebounce
        interval: 100
        onTriggered: Hyprland.refreshWorkspaces()
    }
}
