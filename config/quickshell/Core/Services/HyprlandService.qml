import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Core
import qs.Core.Services
pragma Singleton

Item {
    id: hyprlandService

    property bool enableAnimations: true
    property real animationSpeedFactor: 1
    property string keyboardLayout: "us"
    property bool wpAutoShuffle: false
    property int wpShuffleInterval: 10
    property bool wpEnableTransitions: true
    readonly property var wallpaperEffects: ["fade", "slide", "zoom", "wipe", "push", "slide up", "zoom out", "curtain", "parallax", "cards", "circle", "diagonal"]
    readonly property var wallpaperDirections: ["left", "right", "up", "down"]
    readonly property var wallpaperEasings: ["linear", "ease-out", "ease-in-out", "spring"]
    readonly property var directionalEffects: ["slide", "wipe", "push", "curtain", "parallax", "cards", "diagonal", "random"]
    property string wpTransitionDirection: "left"
    property string wpTransitionEasing: "ease-out"
    property string wpTransitionType: "fade"
    property int wpTransitionStep: 120
    property string wpResizeMode: "crop"
    property bool hyprBlur: false
    // Keep existing per-surface choices until the user changes the master switch.
    property bool hyprWindowBlur: false
    property bool hyprShellBlur: false
    property bool hyprPopupBlur: false
    property bool customBlur: false
    property bool powerSaverActive: false
    readonly property bool effectsSuspended: powerSaverActive || DisplayProfileService.gameModeActive
    readonly property bool shellBlurActive: CompositorService.isHyprland && hyprBlur && hyprShellBlur && !effectsSuspended
    readonly property var blurProfiles: [
        { text: "Performance", value: "performance", size: 3, passes: 1 },
        { text: "Balanced", value: "balanced", size: 4, passes: 2 },
        { text: "Quality", value: "quality", size: 6, passes: 4 },
        { text: "Custom", value: "custom" }
    ]
    readonly property string blurProfile: customBlur ? "custom"
        : (blurProfiles.find(p => p.size === hyprBlurSize && p.passes === hyprBlurPasses)?.value ?? "custom")

    function selectBlurProfile(value) {
        customBlur = value === "custom";
        if (!customBlur) {
            const profile = blurProfiles.find(p => p.value === value);
            hyprBlurSize = profile.size;
            hyprBlurPasses = profile.passes;
        }
    }

    property int hyprRounding: Constants.size3Xl
    property int hyprActiveOpacity: 100
    property int hyprInactiveOpacity: 100
    property int hyprBlurSize: 4
    property int hyprBlurPasses: 2
    property int hyprGapsIn: 4
    property int hyprGapsOut: 8
    property int hyprBorderSize: 0
    property bool hyprShadow: true
    property int hyprShadowRange: 8
    property int hyprShadowRenderPower: 3
    property real mouseSensitivity: 0
    property string mouseAccelProfile: "flat"
    property bool mouseNaturalScroll: false
    property real mouseScrollFactor: 1
    property bool mouseLeftHanded: false
    property int mouseFollowMouse: 1
    property int cursorInactiveTimeout: 5
    property bool cursorNoWarps: false
    property bool touchpadNaturalScroll: true
    property bool touchpadTapToClick: true
    property bool touchpadDisableWhileTyping: true
    property bool hyprPrefsLoaded: false
    property bool isSyncing: false
    property bool isTrueFullscreen: false
    // Output names that currently show a true-fullscreen (mode 2) window on
    // their active workspace. Replaced as a whole to notify bindings.
    property var trueFullscreenOutputs: ({})

    function reloadHyprPrefs() {
        if (!CompositorService.isHyprland)
            return ;

        if (!readHyprPrefsProc.running)
            readHyprPrefsProc.running = true;

    }

    function isTrueFullscreenOnOutput(output) {
        return !!output && hyprlandService.trueFullscreenOutputs[output] === true;
    }

    function anyOutputHasWorkspaceFullscreen() {
        const monitors = Hyprland.monitors?.values ?? [];
        return monitors.some(monitor => monitor?.activeWorkspace?.hasFullscreen === true);
    }

    function clearFullscreenOutputs() {
        if (Object.keys(hyprlandService.trueFullscreenOutputs).length > 0)
            hyprlandService.trueFullscreenOutputs = ({});

        hyprlandService.isTrueFullscreen = false;
    }

    function checkFullscreen() {
        if (!CompositorService.isHyprland || !anyOutputHasWorkspaceFullscreen()) {
            clearFullscreenOutputs();
            return;
        }

        // Workspace flags only distinguish "some fullscreen"; query clients to
        // separate windowed/maximized fullscreen from true fullscreen per output.
        fullscreenQueryTimer.restart();
    }

    function queryFullscreen() {
        if (!CompositorService.isHyprland || !anyOutputHasWorkspaceFullscreen()) {
            clearFullscreenOutputs();
            return;
        }
        if (checkFullscreenProc.running) {
            checkFullscreenProc.refreshPending = true;
            return;
        }
        checkFullscreenProc.running = true;
    }

    function applyHyprlandSettings() {
        if (!hyprPrefsLoaded || isSyncing || effectsSuspended)
            return ;

        applySettingsTimer.restart();
    }

    function setPowerSaverMode(enabled) {
        if (!CompositorService.isHyprland)
            return ;

        const wasSuspended = powerSaverActive;
        powerSaverActive = enabled;
        if (DisplayProfileService.gameModeActive)
            return;

        // Temporary overrides must never replace the saved blur preferences.
        if (enabled) {
            animationsProc.command = ["hyprctl", "eval", "hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false } } })"];
            animationsProc.running = false;
            animationsProc.running = true;
        } else if (wasSuspended) {
            // A no-op preference write would leave the runtime override active.
            animationsProc.running = false;
            animationsProc.command = ["hyprctl", "reload"];
            animationsProc.running = true;
        }
    }

    function startupAnimations() {
    }

    function ensureEnabledLayout() {
        if (!CompositorService.isHyprland)
            return;

        const layouts = SettingsService.enabledKbLayouts;
        if (!Array.isArray(layouts) || layouts.includes(keyboardLayout))
            return;

        const primary = layouts.find(code => typeof code === "string" && /^[a-zA-Z0-9_-]+$/.test(code));
        if (primary)
            keyboardLayout = primary;
    }

    function triggerStartupTimer() {
        if (!CompositorService.isHyprland)
            return ;

        startupApplyTimer.start();
    }

    function applyMouseSettings() {
        if (!hyprPrefsLoaded || isSyncing)
            return ;

        applyMouseSettingsTimer.restart();
    }

    onEnableAnimationsChanged: {
        if (SettingsService.settingsLoaded && hyprPrefsLoaded && !isSyncing && !DisplayProfileService.gameModeActive) {
            animationsProc.running = false;
            animationsProc.command = ["hyprctl", "eval", "hl.config({ animations = { enabled = " + (enableAnimations ? "true" : "false") + " } })"];
            animationsProc.running = true;
            let jsonArgs = {
                "animations": {
                    "enabled": enableAnimations
                }
            };
            patchUserPrefsProc.save(jsonArgs);
        }
    }
    onAnimationSpeedFactorChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onWpAutoShuffleChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onWpShuffleIntervalChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onWpEnableTransitionsChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onWpTransitionTypeChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onWpTransitionDirectionChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onWpTransitionEasingChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onWpTransitionStepChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onWpResizeModeChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

    }
    onKeyboardLayoutChanged: {
        if (!SettingsService.settingsLoaded)
            return ;

        // The layout can change from Hyprland itself, when the user presses
        // the keybind, and that path sets isSyncing to avoid pushing the
        // value back to Hyprland. The saved value still has to be updated,
        // otherwise the startup timer would restore the previous layout on
        // the next run.
        SettingsService.saveSettings();
        if (CompositorService.isHyprland && !isSyncing) {
            changeLayoutProc.command = ["hyprctl", "eval", "hl.config({ input = { kb_layout = '" + keyboardLayout + "' } })"];
            changeLayoutProc.running = false;
            changeLayoutProc.running = true;
        }
    }
    onHyprBlurChanged: {
        if (isSyncing || !hyprPrefsLoaded)
            return;

        hyprWindowBlur = hyprBlur;
        hyprShellBlur = hyprBlur;
        hyprPopupBlur = hyprBlur;
        applyHyprlandSettings();
    }
    onCustomBlurChanged: applyHyprlandSettings()
    onHyprRoundingChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onHyprActiveOpacityChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onHyprInactiveOpacityChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onHyprBlurSizeChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onHyprBlurPassesChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onHyprGapsInChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onHyprGapsOutChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onHyprBorderSizeChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onHyprShadowChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onHyprShadowRangeChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onHyprShadowRenderPowerChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyHyprlandSettings();

    }
    onMouseSensitivityChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    onMouseAccelProfileChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    onMouseNaturalScrollChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    onMouseScrollFactorChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    onMouseLeftHandedChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    onMouseFollowMouseChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    onCursorInactiveTimeoutChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    onCursorNoWarpsChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    onTouchpadNaturalScrollChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    onTouchpadTapToClickChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    onTouchpadDisableWhileTypingChanged: {
        if (hyprPrefsLoaded && !isSyncing)
            applyMouseSettings();

    }
    Component.onCompleted: {
        reloadHyprPrefs();
        checkFullscreen();
    }

    Timer {
        id: applySettingsTimer

        interval: 50
        repeat: false
        onTriggered: {
            if (!hyprPrefsLoaded || isSyncing || effectsSuspended)
                return ;

            let ao = (hyprActiveOpacity / 100).toFixed(2);
            let io = (hyprInactiveOpacity / 100).toFixed(2);
            let jsonArgs = {
                "animations": {
                    "enabled": enableAnimations
                },
                "minflair": {
                    "window": hyprWindowBlur,
                    "shell": hyprShellBlur,
                    "custom": customBlur
                },
                "general": {
                    "gaps_in": hyprGapsIn,
                    "gaps_out": hyprGapsOut,
                    "border_size": hyprBorderSize
                },
                "decoration": {
                    "rounding": hyprRounding,
                    "active_opacity": parseFloat(ao),
                    "inactive_opacity": parseFloat(io),
                    "blur": {
                        "enabled": hyprBlur,
                        "popups": hyprPopupBlur,
                        "size": hyprBlurSize,
                        "passes": hyprBlurPasses
                    },
                    "shadow": {
                        "enabled": hyprShadow,
                        "range": hyprShadowRange,
                        "render_power": hyprShadowRenderPower
                    }
                }
            };
            patchUserPrefsProc.save(jsonArgs);
        }
    }

    Timer {
        id: applyMouseSettingsTimer

        interval: 100
        repeat: false
        onTriggered: {
            if (!hyprPrefsLoaded || isSyncing)
                return ;

            let evalCmd = "hl.config({ " + "input = { " + "sensitivity = " + mouseSensitivity.toFixed(2) + ", " + (mouseAccelProfile !== "" ? "accel_profile = '" + mouseAccelProfile + "', " : "") + "natural_scroll = " + (mouseNaturalScroll ? "true" : "false") + ", " + "scroll_factor = " + mouseScrollFactor.toFixed(2) + ", " + "left_handed = " + (mouseLeftHanded ? "true" : "false") + ", " + "follow_mouse = " + mouseFollowMouse + ", " + "touchpad = { " + "natural_scroll = " + (touchpadNaturalScroll ? "true" : "false") + ", " + "tap_to_click = " + (touchpadTapToClick ? "true" : "false") + ", " + "disable_while_typing = " + (touchpadDisableWhileTyping ? "true" : "false") + "} " + "}, " + "cursor = { " + "inactive_timeout = " + cursorInactiveTimeout + ", " + "no_warps = " + (cursorNoWarps ? "true" : "false") + "} " + "})";
            mouseApplyProc.command = ["hyprctl", "eval", evalCmd];
            mouseApplyProc.running = false;
            mouseApplyProc.running = true;
            let jsonArgs = {
                "input": {
                    "sensitivity": parseFloat(mouseSensitivity.toFixed(2)),
                    "accel_profile": mouseAccelProfile,
                    "natural_scroll": mouseNaturalScroll,
                    "scroll_factor": parseFloat(mouseScrollFactor.toFixed(2)),
                    "left_handed": mouseLeftHanded,
                    "follow_mouse": mouseFollowMouse,
                    "touchpad": {
                        "natural_scroll": touchpadNaturalScroll,
                        "tap_to_click": touchpadTapToClick,
                        "disable_while_typing": touchpadDisableWhileTyping
                    }
                },
                "cursor": {
                    "inactive_timeout": cursorInactiveTimeout,
                    "no_warps": cursorNoWarps
                }
            };
            patchUserPrefsProc.save(jsonArgs);
        }
    }

    Process {
        id: mouseApplyProc
    }

    Timer {
        id: startupApplyTimer

        interval: 1000
        running: false
        repeat: false
        onTriggered: {
            changeLayoutProc.command = ["hyprctl", "eval", "hl.config({ input = { kb_layout = '" + hyprlandService.keyboardLayout + "' } })"];
            changeLayoutProc.running = false;
            changeLayoutProc.running = true;
        }
    }

    Process {
        id: animationsProc
    }

    Process {
        id: changeLayoutProc
    }

    Process {
        id: patchUserPrefsProc

        // Finish an in-flight write. Coalesce subsequent edits by section.
        property var pending: null

        function save(changes) {
            if (running) {
                pending = Object.assign({}, pending, changes);
                return;
            }
            command = ["python3", Quickshell.shellDir + "/Core/Services/scripts/update_hypr_prefs.py", JSON.stringify(changes)];
            running = true;
        }

        onExited: code => {
            if (code !== 0)
                console.warn("Could not save Hyprland preferences", code);
            if (pending) {
                const changes = pending;
                pending = null;
                save(changes);
            }
        }
    }

    Timer {
        id: fullscreenQueryTimer

        interval: 50
        repeat: false
        onTriggered: hyprlandService.queryFullscreen()
    }

    Process {
        id: checkFullscreenProc

        property bool refreshPending: false
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (checkFullscreenProc.refreshPending)
                    return;

                const outputs = {};
                try {
                    const clients = JSON.parse(text);
                    const monitors = Hyprland.monitors?.values ?? [];
                    for (const client of clients) {
                        if (!client || client.fullscreen !== 2)
                            continue;

                        const monitor = monitors.find(item => item && item.id === client.monitor);
                        if (!monitor || !monitor.name)
                            continue;

                        const workspaceId = client.workspace ? client.workspace.id : undefined;
                        const activeWorkspaceId = monitor.activeWorkspace ? monitor.activeWorkspace.id : undefined;
                        if (workspaceId !== undefined && activeWorkspaceId !== undefined && workspaceId !== activeWorkspaceId)
                            continue;

                        outputs[monitor.name] = true;
                    }
                } catch (error) {
                    console.warn("Could not read fullscreen outputs from Hyprland", error);
                }

                hyprlandService.trueFullscreenOutputs = outputs;
                const focusedMonitor = Hyprland.focusedMonitor;
                hyprlandService.isTrueFullscreen = !!(focusedMonitor && focusedMonitor.name && outputs[focusedMonitor.name] === true);
            }
        }
        onExited: {
            if (refreshPending) {
                refreshPending = false;
                hyprlandService.checkFullscreen();
            }
        }
    }

    Timer {
        id: reapplyGameModeTimer

        interval: 100
        repeat: false
        onTriggered: {
            if (DisplayProfileService.gameModeActive)
                DisplayProfileService.applyGameMode(true);
            else if (powerSaverActive)
                setPowerSaverMode(true);

        }
    }

    Connections {
        function onFocusedWorkspaceHasFullscreenChanged() {
            hyprlandService.checkFullscreen();
        }

        function onHyprlandEvent(event) {
            if (event.name === "activelayout") {
                activeLayoutProc.running = true;
            } else if (event.name === "fullscreen" || event.name === "activewindow" || event.name === "activewindowv2" || event.name === "workspace" || event.name === "workspacev2" || event.name === "focusedmon" || event.name === "openwindow" || event.name === "closewindow" || event.name === "movewindow" || event.name === "movewindowv2" || event.name === "monitoradded" || event.name === "monitorremoved" || event.name === "activespecial") {
                hyprlandService.checkFullscreen();
            } else if (event.name === "configreloaded") {
                if (SettingsService.settingsLoaded)
                    startupApplyTimer.restart();
                if (effectsSuspended)
                    reapplyGameModeTimer.restart();
                else
                    hyprlandService.reloadHyprPrefs();
            }
        }

        target: CompositorService
    }

    Process {
        id: activeLayoutProc

        command: ["sh", "-c", "hyprctl devices -j | jq -r '(.keyboards | (map(select(.main == true))[0] // .[0])) | (((.layout // \"\") | split(\",\"))[(.active_layout_index // 0)] // \"\") + \"|\" + (.active_keymap // \"\")'"]

        stdout: SplitParser {
            onRead: (data) => {
                if (!data)
                    return ;

                let parts = data.trim().split("|");
                let xkbCode = parts[0] ? parts[0].trim() : "";
                let raw = parts[1] ? parts[1].trim() : "";
                let code = "us";
                // Comprehensive map of Hyprland keymap display names to XKB layout codes
                const layoutMap = {
                    "Arabic": "ara",
                    "English (US)": "us",
                    "English (UK)": "gb",
                    "English": "us",
                    "Spanish (Latin American)": "latam",
                    "Spanish (Spain)": "es",
                    "Spanish": "latam",
                    "French (Canada)": "ca",
                    "French": "fr",
                    "German": "de",
                    "Italian": "it",
                    "Portuguese (Brazil)": "br",
                    "Portuguese": "pt",
                    "Russian": "ru",
                    "Ukrainian": "ua",
                    "Polish": "pl",
                    "Turkish": "tr",
                    "Japanese": "jp",
                    "Korean": "kr",
                    "Dutch": "nl",
                    "Swedish": "se",
                    "Norwegian": "no",
                    "Danish": "dk",
                    "Finnish": "fi",
                    "Czech": "cz",
                    "Greek": "gr",
                    "Hebrew": "il"
                };
                // Prefer the exact XKB layout code already reported by Hyprland
                if (xkbCode !== "" && xkbCode !== "null" && xkbCode !== "undefined") {
                    code = xkbCode;
                } else if (layoutMap[raw] !== undefined) {
                    code = layoutMap[raw];
                } else {
                    let matched = false;
                    for (let key of Object.keys(layoutMap)) {
                        if (raw.indexOf(key) !== -1) {
                            code = layoutMap[key];
                            matched = true;
                            break;
                        }
                    }
                    if (!matched) {
                        let candidate = raw.toLowerCase().split(" ")[0];
                        if (candidate.length >= 2 && candidate.length <= 4)
                            code = candidate;
                        else
                            code = "us";
                    }
                }
                // Hyprland may report its file defaults before the saved
                // layout is applied. Never persist a disabled layout.
                const layouts = SettingsService.enabledKbLayouts;
                if (!SettingsService.settingsLoaded || startupApplyTimer.running)
                    return;
                if (Array.isArray(layouts) && layouts.length && !layouts.includes(code))
                    return;

                if (hyprlandService.keyboardLayout !== code) {
                    hyprlandService.isSyncing = true;
                    hyprlandService.keyboardLayout = code;
                    hyprlandService.isSyncing = false;
                }
            }
        }

    }

    Process {
        id: readHyprPrefsProc

        command: ["python3", Quickshell.shellDir + "/Core/Services/scripts/read_hypr_prefs.py"]
        stdout: SplitParser {
            onRead: (data) => {
                if (data && data.trim() !== "") {
                    if (effectsSuspended || applySettingsTimer.running || patchUserPrefsProc.running)
                        return ;

                    try {
                        let prefs = JSON.parse(data.trim());
                        if (prefs["decoration:blur:enabled"] === undefined)
                            return;
                        hyprlandService.isSyncing = true;
                        hyprlandService.hyprPrefsLoaded = true;
                        hyprBlur = !!prefs["decoration:blur:enabled"];
                        hyprWindowBlur = prefs.window ?? true;
                        hyprShellBlur = prefs.shell ?? true;
                        hyprPopupBlur = !!prefs["decoration:blur:popups"];
                        customBlur = prefs.custom ?? false;

                        if (prefs["decoration:rounding"] !== undefined)
                            hyprRounding = prefs["decoration:rounding"];

                        if (prefs["decoration:active_opacity"] !== undefined)
                            hyprActiveOpacity = Math.round(prefs["decoration:active_opacity"] * 100);

                        if (prefs["decoration:inactive_opacity"] !== undefined)
                            hyprInactiveOpacity = Math.round(prefs["decoration:inactive_opacity"] * 100);

                        if (prefs["decoration:blur:size"] !== undefined)
                            hyprBlurSize = prefs["decoration:blur:size"];

                        if (prefs["decoration:blur:passes"] !== undefined)
                            hyprBlurPasses = prefs["decoration:blur:passes"];

                        if (prefs["general:gaps_in"] !== undefined)
                            hyprGapsIn = prefs["general:gaps_in"];

                        if (prefs["general:gaps_out"] !== undefined)
                            hyprGapsOut = prefs["general:gaps_out"];

                        if (prefs["general:border_size"] !== undefined)
                            hyprBorderSize = prefs["general:border_size"];

                        if (prefs["decoration:shadow:enabled"] !== undefined)
                            hyprShadow = prefs["decoration:shadow:enabled"];

                        if (prefs["decoration:shadow:range"] !== undefined)
                            hyprShadowRange = prefs["decoration:shadow:range"];

                        if (prefs["decoration:shadow:render_power"] !== undefined)
                            hyprShadowRenderPower = prefs["decoration:shadow:render_power"];

                        if (prefs["animations:enabled"] !== undefined)
                            enableAnimations = prefs["animations:enabled"];

                        if (prefs["input:sensitivity"] !== undefined)
                            mouseSensitivity = prefs["input:sensitivity"];

                        if (prefs["input:accel_profile"] !== undefined && prefs["input:accel_profile"] !== "[[EMPTY]]")
                            mouseAccelProfile = prefs["input:accel_profile"];

                        if (prefs["input:natural_scroll"] !== undefined)
                            mouseNaturalScroll = prefs["input:natural_scroll"];

                        if (prefs["input:scroll_factor"] !== undefined)
                            mouseScrollFactor = prefs["input:scroll_factor"];

                        if (prefs["input:left_handed"] !== undefined)
                            mouseLeftHanded = prefs["input:left_handed"];

                        if (prefs["input:follow_mouse"] !== undefined)
                            mouseFollowMouse = prefs["input:follow_mouse"];

                        if (prefs["cursor:inactive_timeout"] !== undefined)
                            cursorInactiveTimeout = Math.round(prefs["cursor:inactive_timeout"]);

                        if (prefs["cursor:no_warps"] !== undefined)
                            cursorNoWarps = prefs["cursor:no_warps"];

                        if (prefs["input:touchpad:natural_scroll"] !== undefined)
                            touchpadNaturalScroll = prefs["input:touchpad:natural_scroll"];

                        if (prefs["input:touchpad:tap-to-click"] !== undefined)
                            touchpadTapToClick = prefs["input:touchpad:tap-to-click"];

                        if (prefs["input:touchpad:disable_while_typing"] !== undefined)
                            touchpadDisableWhileTyping = prefs["input:touchpad:disable_while_typing"];

                    } catch (e) {
                        console.error("Error parsing hypr prefs: " + e);
                    } finally {
                        hyprlandService.isSyncing = false;
                    }
                }
            }
        }

    }

}
