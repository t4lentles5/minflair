pragma Singleton

import QtQuick
import Quickshell

Item {
    readonly property bool isNiri: !!Quickshell.env("NIRI_SOCKET")
    readonly property bool isHyprland: !isNiri && !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
    readonly property real shellAnimationSpeed: isNiri
        ? SettingsService.niriShellAnimationSpeed
        : HyprlandService.enableAnimations ? HyprlandService.animationSpeedFactor : 0
    readonly property bool shellAnimationsEnabled: shellAnimationSpeed > 0
        && (!isNiri || (!DisplayProfileService.gameModeActive && SystemInfoService.powerProfile !== "power-saver"))
    readonly property bool shellShadow: isNiri ? SettingsService.niriShellShadow : HyprlandService.hyprShadow
    readonly property bool shadowsActive: shellShadow && !DisplayProfileService.gameModeActive && SystemInfoService.powerProfile !== "power-saver"
    readonly property int shellShadowRange: isNiri ? SettingsService.niriShellShadowRange : HyprlandService.hyprShadowRange
    readonly property int shellShadowSpread: isNiri ? SettingsService.niriShellShadowSpread : HyprlandService.hyprShadowRenderPower
    readonly property var backend: backendLoader.item
    readonly property bool focusedWorkspaceHasFullscreen: !!backend?.focusedWorkspaceHasFullscreen
    signal hyprlandEvent(var event)

    function workspacesForOutput(output) {
        return backend?.workspacesForOutput(output) ?? [];
    }

    function activeWorkspaceForOutput(output) {
        return backend?.activeWorkspaceForOutput(output) ?? null;
    }

    function workspaceHasFullscreenForOutput(output) {
        if (!backend || typeof backend.workspaceHasFullscreenForOutput !== "function")
            return false;

        return backend.workspaceHasFullscreenForOutput(output);
    }

    function focusWorkspace(id) {
        backend?.focusWorkspace(id);
    }

    function launchShell(command) {
        if (command)
            backend?.launchShell(command);
    }

    function togglePinnedWindow() {
        if (isNiri)
            backend?.togglePinnedWindow();
    }

    Loader {
        id: backendLoader
        active: isHyprland || isNiri
        source: isNiri ? "Compositors/NiriBackend.qml" : "Compositors/HyprlandBackend.qml"
    }

    Connections {
        target: isHyprland ? backend : null

        function onRawEvent(event) {
            hyprlandEvent(event);
        }
    }
}
