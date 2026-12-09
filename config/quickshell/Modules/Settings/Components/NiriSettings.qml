import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Components
import qs.Core.Services

ColumnLayout {
    id: root

    required property string section
    property var values: null
    property string error: ""
    property string selectedOutput: ""
    property var activeChange: null
    property var queuedChanges: []
    readonly property var outputs: values?.outputs ?? []
    readonly property var currentOutput: outputs.find(output => output.name === selectedOutput)
    readonly property var modes: (currentOutput?.modes ?? []).map(mode =>
        mode.width + "x" + mode.height + "@" + (mode.refresh_rate / 1000).toFixed(3))
    readonly property bool blurRequested: windowValue("blur", false)
    readonly property bool blurSuspended: DisplayProfileService.appliedNiriProfile !== "normal"
    readonly property bool blurEffective: blurRequested && !blurSuspended && values?.blurAvailable === true
    readonly property bool editableOutput: !!currentOutput?.logical

    Layout.fillWidth: true
    spacing: Constants.sizeLg
    Component.onCompleted: run()

    function run(change) {
        if (operation.running)
            return;
        error = "";
        activeChange = change ?? null;
        let command = ["python3", Quickshell.shellDir + "/Scripts/system/niri_settings.py"];
        if (change)
            command.push(JSON.stringify(change));
        operation.command = command;
        operation.running = true;
    }

    function apply(key, value, output) {
        const change = {key: key, value: value, output: output};
        if (operation.running || queuedChanges.length)
            queuedChanges = queuedChanges.concat(change);
        else
            run(change);
    }

    function runNextChange() {
        if (!operation.running && queuedChanges.length) {
            const change = queuedChanges[0];
            queuedChanges = queuedChanges.slice(1);
            run(change);
        }
    }

    function windowValue(key, fallback) {
        for (let i = queuedChanges.length - 1; i >= 0; i--) {
            if (queuedChanges[i].key === key)
                return queuedChanges[i].value;
        }
        if (activeChange?.key === key)
            return activeChange.value;
        return values?.[key] ?? fallback;
    }

    Process {
        id: operation

        stdout: StdioCollector {
            id: response
        }

        onExited: code => {
            const change = root.activeChange;
            try {
                if (code !== 0)
                    throw new Error("Could not run the Niri settings helper.");
                const result = JSON.parse(response.text);
                if (result.error)
                    throw new Error(result.error);
                root.values = Object.assign({}, root.values, result);
                if (!root.currentOutput)
                    root.selectedOutput = root.outputs[0]?.name ?? "";
                if (change && ["mode", "scale", "position"].includes(change.key))
                    refreshDisplays.restart();
            } catch (failure) {
                root.error = failure.message;
            } finally {
                root.activeChange = null;
                Qt.callLater(root.runNextChange);
            }
        }
    }

    Timer {
        id: refreshDisplays

        interval: 500
        onTriggered: root.run()
    }

    ThemedText {
        Layout.fillWidth: true
        visible: root.error !== "" || root.values === null
        text: root.error || "Reading Niri settings…"
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }

    ThemedButton {
        visible: root.values === null && root.error !== ""
        text: "Retry"
        onClicked: root.run()
    }

    AppGroup {
        title: "Mouse & Touchpad"
        icon: "cursor"
        visible: root.section === "pointer" && root.values !== null

        SettingSpinBox {
            label: "Pointer sensitivity"
            from: -1
            to: 1
            stepSize: 0.1
            decimals: 1
            value: root.windowValue("mouseSensitivity", 0)
            onMoved: value => root.apply("mouseSensitivity", value)
        }

        ThemedSelect {
            label: "Acceleration profile"
            model: ["Adaptive", "Flat"]
            currentIndex: root.windowValue("mouseAcceleration", "adaptive") === "flat" ? 1 : 0
            onActivated: index => root.apply("mouseAcceleration", index === 1 ? "flat" : "adaptive")
        }

        SettingSpinBox {
            label: "Mouse scroll speed"
            from: 0.1
            to: 10
            stepSize: 0.1
            decimals: 1
            value: root.windowValue("mouseScrollFactor", 1)
            onMoved: value => root.apply("mouseScrollFactor", value)
        }

        SettingSpinBox {
            label: "Hide cursor after inactivity"
            description: "Set to 0 to use the Niri configuration default"
            from: 0
            to: 30
            suffix: " s"
            value: root.windowValue("cursorHideMs", 0) / 1000
            onMoved: value => root.apply("cursorHideMs", value * 1000)
        }

        Repeater {
            model: [
                { key: "mouseLeftHanded", label: "Left-handed mouse" },
                { key: "mouseNaturalScroll", label: "Natural mouse scrolling" },
                { key: "focusFollowsMouse", label: "Focus follows mouse" },
                { key: "cursorWarp", label: "Move cursor to focused windows" },
                { key: "touchpadTap", label: "Tap to click" },
                { key: "touchpadNaturalScroll", label: "Natural touchpad scrolling" },
                { key: "touchpadDisableWhileTyping", label: "Disable touchpad while typing" }
            ]
            delegate: ThemedSelect {
                required property var modelData
                label: modelData.label
                enabled: !root.values?.[modelData.key + "Configured"]
                model: ["Off", "On"]
                currentIndex: root.windowValue(modelData.key, false) ? 1 : 0
                onActivated: index => root.apply(modelData.key, index === 1)
            }
        }

        ThemedSelect {
            label: "Touchpad"
            model: ["Off", "On"]
            currentIndex: root.values?.touchpadDisabled ? 0 : 1
            onActivated: index => root.apply("touchpad", index === 1 ? "on" : "off")
        }
    }

    AppGroup {
        title: "Displays"
        icon: "monitor"
        visible: root.section === "windows" && root.values !== null

        ThemedSelect {
            label: "Display"
            model: root.outputs.map(output => output.name)
            currentIndex: model.indexOf(root.selectedOutput)
            fallbackText: "No displays"
            onActivated: index => root.selectedOutput = model[index]
        }

        ThemedText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.values?.displayError
                || (root.currentOutput && !root.currentOutput.logical ? "This display is disabled." : "")
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
        }

        ThemedSelect {
            label: "Resolution and refresh rate"
            model: root.modes
            comboWidth: 220
            currentIndex: root.currentOutput?.current_mode ?? -1
            enabled: root.editableOutput
            onActivated: index => root.apply("mode", model[index], root.selectedOutput)
        }

        SettingSpinBox {
            label: "Scale"
            from: 0.5
            to: 10
            stepSize: 0.25
            decimals: 2
            value: root.currentOutput?.logical?.scale ?? 1
            enabled: root.editableOutput
            onMoved: value => root.apply("scale", value, root.selectedOutput)
        }

        RowLayout {
            enabled: root.editableOutput
            spacing: Constants.sizeSm

            ThemedTextField {
                id: positionX

                label: "X position"
                text: String(root.currentOutput?.logical?.x ?? 0)
                showSubmitHint: false
            }

            ThemedTextField {
                id: positionY

                label: "Y position"
                text: String(root.currentOutput?.logical?.y ?? 0)
                showSubmitHint: false
            }

            ThemedButton {
                text: "Apply position"
                disabled: !/^-?\d+$/.test(positionX.text) || !/^-?\d+$/.test(positionY.text)
                onClicked: root.apply("position", [Number(positionX.text), Number(positionY.text)], root.selectedOutput)
            }
        }

        ThemedButton {
            text: "Refresh displays"
            onClicked: root.run()
        }
    }

    AppGroup {
        title: "Window layout"
        icon: "window"
        visible: root.section === "windows" && root.values !== null

        SettingSpinBox {
            label: "Inner window gaps"
            to: 100
            suffix: " px"
            value: root.windowValue("gaps", 8)
            onMoved: value => root.apply("gaps", value)
        }

        SettingSpinBox {
            label: "Outer window gaps"
            from: 0
            to: 100
            suffix: " px"
            value: root.windowValue("outerGap", 8)
            onMoved: value => root.apply("outerGap", value)
        }

        SettingSpinBox {
            label: "Corner radius"
            description: root.values?.customRounding
                ? "Custom per-corner radii. Set a value to use it for every corner." : ""
            to: 100
            suffix: " px"
            value: root.windowValue("rounding", 32)
            onMoved: value => root.apply("rounding", value)
        }

        ThemedSelect {
            label: "Window borders"
            model: ["Off", "On"]
            currentIndex: root.values?.borderEnabled ? 1 : 0
            onActivated: index => root.apply("borderEnabled", index === 1)
        }

        SettingSpinBox {
            label: "Border width"
            to: 20
            suffix: " px"
            description: "A positive width enables borders"
            value: root.windowValue("border", 4)
            onMoved: value => root.apply("border", value)
        }
    }

    AppGroup {
        title: "Window effects"
        icon: "sparkles"
        visible: root.section === "effects" && root.values !== null

        ThemedSelect {
            label: "Animations"
            model: ["Off", "On"]
            currentIndex: root.values?.animations ? 1 : 0
            onActivated: index => root.apply("animations", index === 1)
        }

        SettingSpinBox {
            label: "Animation duration"
            description: "Values below 1 speed up animations"
            from: 0.1
            to: 10
            stepSize: 0.1
            decimals: 1
            suffix: "×"
            value: root.values?.slowdown ?? 1
            enabled: !!root.values?.animations
            onMoved: value => root.apply("slowdown", value)
        }

        SettingSpinBox {
            label: "Window opacity"
            from: 20
            to: 100
            suffix: "%"
            value: (root.values?.opacity ?? 1) * 100
            onMoved: value => root.apply("opacity", value / 100)
        }

        ThemedSelect {
            label: "Window shadows"
            model: ["Off", "On"]
            currentIndex: root.values?.shadow ? 1 : 0
            onActivated: index => root.apply("shadow", index === 1)
        }

        SettingSpinBox {
            label: "Window shadow softness"
            to: 100
            suffix: " px"
            enabled: !!root.values?.shadow
            value: root.windowValue("shadowSoftness", 30)
            onMoved: value => root.apply("shadowSoftness", value)
        }

        SettingSpinBox {
            label: "Window shadow spread"
            to: 100
            suffix: " px"
            enabled: !!root.values?.shadow
            value: root.windowValue("shadowSpread", 5)
            onMoved: value => root.apply("shadowSpread", value)
        }

        ThemedButton {
            visible: !!DisplayProfileService.niriProfileError
            text: "Retry Niri profile"
            onClicked: DisplayProfileService.applyNiriProfile()
        }

        ThemedSelect {
            label: "Window and panel blur"
            description: !root.blurRequested ? "" : root.blurSuspended
                ? "Temporarily disabled by the active profile"
                : root.values?.blurAvailable === false ? "Disabled in the active Niri configuration" : ""
            model: ["Off", "On"]
            currentIndex: root.windowValue("blur", false) ? 1 : 0
            onActivated: index => root.apply("blur", index === 1)
        }

        SettingSpinBox {
            label: "Blur offset"
            from: 1
            to: 15
            enabled: root.blurEffective
            value: root.windowValue("blurOffset", 3)
            onMoved: value => root.apply("blurOffset", value)
        }

        SettingSpinBox {
            label: "Blur passes"
            from: 1
            to: 10
            enabled: root.blurEffective
            value: root.windowValue("blurPasses", 3)
            onMoved: value => root.apply("blurPasses", value)
        }
    }

    AppGroup {
        title: "Shell effects"
        icon: "sparkles"
        visible: root.section === "effects" && root.values !== null

        SettingSpinBox {
            label: "Shell animation speed"
            from: 0
            to: 2
            stepSize: 0.1
            decimals: 1
            suffix: "×"
            allowOff: true
            offText: "Off"
            value: SettingsService.niriShellAnimationSpeed
            onMoved: value => {
                SettingsService.niriShellAnimationSpeed = value;
                SettingsService.saveSettings();
            }
        }

        SettingSpinBox {
            label: "Panel background opacity"
            from: 50
            to: 100
            suffix: "%"
            value: Theme.bgOpacity * 100
            onMoved: value => {
                Theme.bgOpacity = value / 100;
                Theme.saveScheme();
            }
        }

        SettingToggle {
            label: "Shell shadows"
            bindTarget: SettingsService
            bindProperty: "niriShellShadow"
            onToggled: SettingsService.saveSettings()
        }

        SettingSpinBox {
            label: "Shell shadow range"
            from: 1
            to: 60
            suffix: " px"
            enabled: SettingsService.niriShellShadow
            value: SettingsService.niriShellShadowRange
            onMoved: value => {
                SettingsService.niriShellShadowRange = value;
                SettingsService.saveSettings();
            }
        }

        SettingSpinBox {
            label: "Shell shadow spread"
            from: 1
            to: 4
            enabled: SettingsService.niriShellShadow
            value: SettingsService.niriShellShadowSpread
            onMoved: value => {
                SettingsService.niriShellShadowSpread = value;
                SettingsService.saveSettings();
            }
        }
    }

    AppGroup {
        title: "Keyboard"
        icon: "keyboard"
        visible: root.section === "keyboard" && root.values !== null

        ThemedTextField {
            label: "XKB layouts"
            placeholderText: "System default · e.g. us,latam"
            enabled: !root.values?.customKeymap
            text: root.values?.layouts ?? ""
            onEditingFinished: {
                const layouts = text.replace(/\s+/g, "");
                if (layouts && layouts !== root.values?.layouts)
                    root.apply("layouts", layouts);
            }
        }

        ThemedText {
            Layout.fillWidth: true
            visible: !!root.values?.customKeymap
            text: "Your Niri configuration uses an XKB keymap file."
            wrapMode: Text.Wrap
        }

        SettingSpinBox {
            label: "Repeat delay"
            to: 2000
            stepSize: 25
            suffix: " ms"
            value: root.values?.repeatDelay ?? 600
            onMoved: value => root.apply("repeatDelay", value)
        }

        SettingSpinBox {
            label: "Repeat rate"
            to: 100
            suffix: " / s"
            value: root.values?.repeatRate ?? 25
            onMoved: value => root.apply("repeatRate", value)
        }
    }
}
