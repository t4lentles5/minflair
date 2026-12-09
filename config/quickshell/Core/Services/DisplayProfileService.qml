import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core.Services
pragma Singleton

Item {
    id: displayProfileService

    property bool nightLightActive: false
    property int nightLightTemperature: 4500
    property bool caffeineActive: false
    property bool gameModeActive: false
    property bool gameModeDaemonDetected: false
    property bool autoActivatedByDaemon: false
    property string appliedNiriProfile: "normal"
    property string niriProfileError: ""
    readonly property string niriProfile: gameModeActive ? "game"
        : SystemInfoService.powerProfile === "power-saver" ? "power-saver" : "normal"
    readonly property string gameModeSubtitle: {
        if (CompositorService.isNiri && niriProfileError)
            return "Profile failed · Click to retry";

        if (!gameModeActive)
            return "Off";

        if (gameModeDaemonDetected)
            return "Playing (gamemoded)";

        return CompositorService.isNiri ? "Performance & VRR" : "Max Perf & Scanout";
    }

    function applyNightLight(state) {
        if (!CompositorService.isHyprland && !CompositorService.isNiri)
            return ;

        if (state) {
            const temperature = displayProfileService.nightLightTemperature;
            if (CompositorService.isNiri)
                // wlsunset requires distinct temperatures. A 1 K difference
                // keeps the manual effect effectively constant all day.
                nightLightProc.command = ["sh", "-c", 'exec wlsunset -t "$1" -T "$2" -S 06:00 -s 18:00', "minflair-night-light", String(temperature), String(temperature + 1)];
            else
                nightLightProc.command = ["hyprsunset", "-t", String(temperature)];
            nightLightProc.running = false;
            nightLightProc.running = true;
        } else {
            nightLightProc.running = false;
            if (CompositorService.isHyprland) {
                pkillSunsetProc.running = false;
                pkillSunsetProc.running = true;
            }
        }
    }

    function applyCaffeine(state) {
        caffeineProc.running = false;
        if (state)
            caffeineProc.running = true;

    }

    function applyGameMode(enable) {
        gameModePwrProc.command = ["python3", Quickshell.shellDir + "/Core/Services/scripts/game_mode.py", enable ? "apply" : "revert"];
        gameModePwrProc.running = false;
        gameModePwrProc.running = true;
        displayProfileService.caffeineActive = enable;
        if (!CompositorService.isHyprland)
            return ;

        if (enable) {
            let evalLua = "hl.config({ animations = { enabled = false }, decoration = { rounding = 0, blur = { enabled = false }, shadow = { enabled = false } }, render = { direct_scanout = 1 }, misc = { vrr = 1 } })";
            hyprGameProc.command = ["hyprctl", "eval", evalLua];
            hyprGameProc.running = false;
            hyprGameProc.running = true;
        } else {
            hyprGameProc.command = ["hyprctl", "reload"];
            hyprGameProc.running = false;
            hyprGameProc.running = true;
        }
    }

    Component.onCompleted: {
        applyNiriProfile();
        if (gameModeActive)
            applyGameMode(true);

    }

    function applyNiriProfile() {
        if (!CompositorService.isNiri || niriProfileProcess.running)
            return;
        niriProfileProcess.requestedProfile = niriProfile;
        niriProfileProcess.errorText = "";
        niriProfileProcess.command = ["python3", Quickshell.shellDir + "/Scripts/system/niri_profile.py", niriProfile];
        niriProfileProcess.running = true;
    }

    onNiriProfileChanged: applyNiriProfile()

    Process {
        id: niriProfileProcess
        property string requestedProfile: ""
        property string errorText: ""

        stderr: SplitParser {
            onRead: line => {
                console.warn("Niri profile:", line);
                niriProfileProcess.errorText += line + "\n";
            }
        }
        onExited: (code, status) => {
            if (code === 0 && status === 0) {
                displayProfileService.appliedNiriProfile = requestedProfile;
                displayProfileService.niriProfileError = "";
            } else {
                displayProfileService.niriProfileError = errorText.trim() || "Could not apply the Niri profile.";
            }

            if (requestedProfile !== displayProfileService.niriProfile)
                Qt.callLater(displayProfileService.applyNiriProfile);
        }
    }
    onNightLightActiveChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

        applyNightLight(nightLightActive);
    }
    onNightLightTemperatureChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

        if (nightLightActive)
            applyNightLight(true);

    }
    onCaffeineActiveChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

        applyCaffeine(caffeineActive);
    }
    onGameModeActiveChanged: {
        if (SettingsService.settingsLoaded)
            SettingsService.saveSettings();

        applyGameMode(gameModeActive);
    }

    Timer {
        id: gameDaemonPollTimer

        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!checkGameDaemonProc.running)
                checkGameDaemonProc.running = true;

        }
    }

    Process {
        id: checkGameDaemonProc

        command: ["python3", Quickshell.shellDir + "/Core/Services/scripts/game_mode.py", "status"]

        stdout: SplitParser {
            onRead: (data) => {
                if (!data)
                    return ;

                try {
                    let info = JSON.parse(data.trim());
                    if (info.gamemode_active) {
                        displayProfileService.gameModeDaemonDetected = true;
                        if (!displayProfileService.gameModeActive) {
                            displayProfileService.autoActivatedByDaemon = true;
                            displayProfileService.gameModeActive = true;
                        }
                    } else {
                        displayProfileService.gameModeDaemonDetected = false;
                        if (displayProfileService.gameModeActive && displayProfileService.autoActivatedByDaemon) {
                            displayProfileService.autoActivatedByDaemon = false;
                            displayProfileService.gameModeActive = false;
                        }
                    }
                } catch (e) {
                }
            }
        }

    }

    Process {
        id: gameModePwrProc
    }

    Process {
        id: hyprGameProc

        onExited: (code) => {
            if (!displayProfileService.gameModeActive)
                HyprlandService.reloadHyprPrefs();

        }
    }

    Process {
        id: nightLightProc

        onExited: (code, status) => {
            if (CompositorService.isNiri && status === 0 && code !== 0 && displayProfileService.nightLightActive) {
                console.warn("Night Light: wlsunset exited with code " + code);
                displayProfileService.nightLightActive = false;
            }
        }

        stderr: SplitParser {
            onRead: (line) => {
                if (CompositorService.isNiri && line.includes("failed"))
                    console.warn("Night Light: " + line);

            }
        }

    }

    Process {
        id: pkillSunsetProc

        command: ["pkill", "hyprsunset"]
    }

    Process {
        id: caffeineProc

        command: ["systemd-inhibit", "--what=idle", "--who=quickshell", "--why=Keep screen active", "--mode=block", "sleep", "infinity"]
    }

}
