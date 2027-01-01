import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core
pragma Singleton

Item {
    id: settingsService

    property var wallpaperCrops: ({
    })
    property bool settingsLoaded: false
    property string packageManagerMode: "install"
    property string aurHelper: "yay"
    property int clipboardMaxItems: 100
    property var enabledKbLayouts: ["us", "latam"]
    property var weatherLocation: null
    property string temperatureUnit: "celsius"
    property string githubUsername: ""
    property string dashboardAvatar: "auto"
    property string dashboardBanner: "wallpaper"
    property var avatarCrop: ({
    })
    property var bannerCrop: ({
    })
    property var customProfileImages: ({
    })
    property string profileNameSource: "auto"
    property string profileName: ""
    property string profileBioSource: "github"
    property string profileBio: ""
    property string githubToken: ""
    property string musicPlayer: "none"
    property string musicPlayerCommand: ""
    property var availableBrowsers: []
    property string launcherBrowser: ""
    property bool launcherFrequentApps: false
    property var launcherLaunchCounts: ({
    })
    property bool isSettingsLoading: settingsLoader.running
    property string quoteCategory: "All"
    property string fontFamily: "Geist"
    property real fontScale: 1
    // The terminal font is a setting of its own, because a terminal needs a
    // monospace font while the system font does not have to be one.
    property string kittyFontFamily: "JetbrainsMono NF"
    property real hyprScale: 1
    property bool clock24h: false
    property bool clockSeconds: false
    property bool desktopWidgetsEnabled: false
    property var desktopClockAppearance: ({})
    property bool desktopClockEnabled: false
    property var desktopClockPositions: ({
    })
    property var desktopMusicAppearance: ({})
    property bool desktopMusicEnabled: false
    property var desktopMusicPositions: ({
    })
    property var desktopSystemAppearance: ({})
    property bool desktopSystemEnabled: false
    property var desktopSystemPositions: ({
    })
    property var desktopGithubAppearance: ({})
    property bool desktopGithubEnabled: false
    property var desktopGithubPositions: ({
    })
    property var desktopFetchAppearance: ({})
    property bool desktopFetchEnabled: false
    property var desktopFetchPositions: ({
    })
    property var desktopWeatherAppearance: ({})
    property bool desktopWeatherEnabled: false
    property var desktopWeatherPositions: ({
    })
    property var desktopTasksAppearance: ({})
    property bool desktopTasksEnabled: false
    property var desktopTasksPositions: ({
    })
    property var desktopCavaAppearance: ({})
    property bool desktopCavaEnabled: false
    property bool clockShowDate: true
    property string cursorTheme: "Bibata-Modern-Classic"
    property real niriShellAnimationSpeed: 1
    property bool niriShellShadow: true
    property int niriShellShadowRange: 8
    property int niriShellShadowSpread: 3
    property int cursorSize: Constants.size2Xl
    property bool barShowApp: true
    property bool barShowMeters: true
    property bool barShowSecondary: false
    property string barStyle: "convex"
    property bool barIslandMode: barStyle === "island"
    readonly property bool barEdgeMode: barStyle === "edge"
    readonly property bool usesBottomDrawer: barConvexMode || barEdgeMode
    property bool barConvexMode: barStyle === "convex"
    property string islandRightMode: "auto"
    property bool islandShowWorkspaces: false
    property bool islandShowTray: false
    property bool islandSinglePill: false
    readonly property int barWidgetHeight: 28
    property string workspaceStyle: "kanji"
    property string workspaceKanjiFont: ""
    property int numberOfWorkspaces: 10
    property string lastLoginAvatar: ""

    // Only seed a new desktop. An existing layout may intentionally omit widgets.
    function useDefaultDesktop() {
        desktopClockAppearance = { radius: 32 };
        desktopFetchAppearance = { style: "Detailed" };
        desktopWeatherAppearance = { style: "Detailed" };
        desktopClockEnabled = true;
        desktopMusicEnabled = true;
        desktopSystemEnabled = true;
        desktopGithubEnabled = true;
        desktopFetchEnabled = true;
        desktopWeatherEnabled = true;
        desktopTasksEnabled = true;
        desktopCavaEnabled = true;
        desktopWidgetsEnabled = true;
    }

    function loadDesktopClock(prefs) {
        const saved = prefs.desktopClockAppearance ?? {};
        const layout = prefs.desktopClockLayout ?? prefs.desktopClockStyle;
        if (!layout) {
            desktopClockAppearance = saved;
            return;
        }

        // Flatten the previous layout settings and preserve the active clock's colors.
        const active = prefs.desktopClockLayout ? saved : saved[layout] ?? {};
        const vertical = layout === "Vertical";
        const colors = Object.assign({}, active.textColors);
        for (const part of ["hours", "minutes", "date", "period"]) {
            if (!colors[part] || colors[part] === "auto")
                colors[part] = vertical && part === "date" ? "accent"
                    : vertical && part === "period" ? "accentComplementary" : "fg";
        }
        colors.weekday = colors.date;
        colors.year = colors.date;
        colors.seconds = colors.minutes;
        desktopClockAppearance = {
            family: active.family ?? "",
            showBackground: active.showBackground ?? (layout !== "Minimal"),
            textColors: colors,
            fontScale: active.fontScale ?? (active.timeSize ? active.timeSize / Constants.size4Xl : 1),
            radius: saved[layout]?.radius ?? Constants.size2Xl,
            dateAbove: vertical
        };
    }

    function saveSettings() {
        saveTimer.restart();
    }

    function load() {
        if (!settingsLoaded && !isSettingsLoading)
            settingsLoader.running = true;

    }

    function applyCursor(theme, size) {
        let t = theme !== undefined ? theme : cursorTheme;
        let s = size !== undefined ? size : cursorSize;
        applyCursorProc.command = ["python3", Quickshell.shellDir + "/Scripts/theme/apply_cursor.py", t, s.toString()];
        applyCursorProc.running = false;
        applyCursorProc.running = true;
    }

    function applyFont(font, size) {
        let f = font !== undefined ? font : fontFamily;
        let s = size !== undefined ? size : Math.round(10 * fontScale);
        applyFontProc.command = ["python3", Quickshell.shellDir + "/Scripts/theme/apply_font.py", f, s.toString()];
        applyFontProc.running = false;
        applyFontProc.running = true;
    }

    // The terminal font is a setting of its own, so it is applied on its own
    // instead of together with the global font.
    function applyKittyFont(family) {
        let f = family !== undefined ? family : kittyFontFamily;
        applyKittyFontProc.command = ["python3", Quickshell.shellDir + "/Scripts/theme/apply_font.py", "--kitty", f];
        applyKittyFontProc.running = false;
        applyKittyFontProc.running = true;
    }

    // Drops a saved browser that is no longer installed, falling back to the
    // system default instead of opening a stale command.
    function syncLauncherBrowser() {
        if (!launcherBrowser)
            return ;

        let list = availableBrowsers || [];
        if (list.length === 0)
            return ;

        for (let i = 0; i < list.length; i++) {
            if (list[i].id === launcherBrowser)
                return ;

        }
        launcherBrowser = "";
    }

    function recordLauncherApp(desktopId) {
        if (!launcherFrequentApps || !desktopId || !settingsLoaded)
            return ;

        const counts = Object.assign({
        }, launcherLaunchCounts);
        counts[desktopId] = (counts[desktopId] || 0) + 1;
        launcherLaunchCounts = counts;
        saveSettings();
    }

    function syncLoginAvatar(refreshGithub = false) {
        const usesGithub = dashboardAvatar === "github" || dashboardAvatar === "auto";
        if (refreshGithub && usesGithub)
            lastLoginAvatar = "";

        const key = JSON.stringify([dashboardAvatar, avatarCrop, usesGithub ? githubUsername : ""]);
        if (!settingsLoaded || settingsSaver.running || avatarExporter.running || key === lastLoginAvatar)
            return ;

        lastLoginAvatar = key;
        avatarExporter.running = true;
    }

    Component.onCompleted: {
        load();
        browsersProc.running = true;
        aurHelperProc.running = true;
    }
    onClipboardMaxItemsChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onEnabledKbLayoutsChanged: {
        if (!settingsLoaded)
            return ;

        HyprlandService.ensureEnabledLayout();
        saveSettings();
    }
    onTemperatureUnitChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onWeatherLocationChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onGithubUsernameChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onGithubTokenChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onMusicPlayerChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onMusicPlayerCommandChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onLauncherFrequentAppsChanged: {
        if (settingsLoaded) {
            if (!launcherFrequentApps)
                launcherLaunchCounts = {
            };

            saveSettings();
        }
    }
    onLauncherBrowserChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onQuoteCategoryChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onFontFamilyChanged: {
        if (settingsLoaded) {
            saveSettings();
            applyFont(fontFamily, Math.round(10 * fontScale));
        }
    }
    onFontScaleChanged: {
        if (settingsLoaded) {
            saveSettings();
            applyFont(fontFamily, Math.round(10 * fontScale));
        }
    }
    onKittyFontFamilyChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onHyprScaleChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onClock24hChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onClockSecondsChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopWidgetsEnabledChanged: {
        if (settingsLoaded)
            saveSettings();
    }
    onDesktopClockAppearanceChanged: {
        if (settingsLoaded)
            saveSettings();
    }
    onDesktopClockEnabledChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopClockPositionsChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopMusicAppearanceChanged: {
        if (settingsLoaded)
            saveSettings();
    }
    onDesktopMusicEnabledChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopMusicPositionsChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopSystemAppearanceChanged: {
        if (settingsLoaded)
            saveSettings();
    }
    onDesktopSystemEnabledChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopSystemPositionsChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopGithubAppearanceChanged: {
        if (settingsLoaded)
            saveSettings();
    }
    onDesktopGithubEnabledChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopGithubPositionsChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopFetchAppearanceChanged: {
        if (settingsLoaded)
            saveSettings();
    }
    onDesktopFetchEnabledChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopFetchPositionsChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopWeatherAppearanceChanged: {
        if (settingsLoaded)
            saveSettings();
    }
    onDesktopWeatherEnabledChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopWeatherPositionsChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopTasksAppearanceChanged: {
        if (settingsLoaded)
            saveSettings();
    }
    onDesktopTasksEnabledChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopTasksPositionsChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onDesktopCavaAppearanceChanged: {
        if (settingsLoaded)
            saveSettings();
    }
    onDesktopCavaEnabledChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onClockShowDateChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onCursorThemeChanged: {
        if (settingsLoaded) {
            saveSettings();
            applyCursor(cursorTheme, cursorSize);
        }
    }
    onCursorSizeChanged: {
        if (settingsLoaded) {
            saveSettings();
            applyCursor(cursorTheme, cursorSize);
        }
    }
    onBarShowAppChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onBarShowMetersChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onBarShowSecondaryChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onBarStyleChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onIslandRightModeChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onIslandShowWorkspacesChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onIslandShowTrayChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onIslandSinglePillChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onWorkspaceStyleChanged: {
        if (settingsLoaded) {
            saveSettings();
            if (workspaceStyle === "kanji" && !workspaceKanjiFont)
                kanjiFontCheck.running = true;

        }
    }
    onNumberOfWorkspacesChanged: {
        if (settingsLoaded)
            saveSettings();

    }
    onSettingsLoadedChanged: {
        if (settingsLoaded)
            syncLoginAvatar();

    }

    // Check the complete numeral set once, including fonts outside the default UI family.
    Process {
        id: kanjiFontCheck

        command: ["fc-list", ":charset=4e00 4e8c 4e09 56db 4e94 516d 4e03 516b 4e5d 5341", "-f", "%{family[0]}\n"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const families = text.split("\n").filter(Boolean);
                settingsService.workspaceKanjiFont = families.find((name) => {
                    return name === "Noto Sans CJK JP";
                }) || families.find((name) => {
                    return name.endsWith(" JP");
                }) || families[0] || "";
            }
        }

    }

    Timer {
        id: saveTimer

        interval: 500
        repeat: false
        onTriggered: {
            let data = {
                "performanceInterval": SystemInfoService.performanceInterval,
                "powerProfile": SystemInfoService.powerProfile,
                "packageManagerChecksEnabled": UpdateService.packageManagerChecksEnabled,
                "packageManagerCheckInterval": UpdateService.packageManagerCheckInterval,
                "clipboardMaxItems": settingsService.clipboardMaxItems,
                "enabledKbLayouts": settingsService.enabledKbLayouts,
                "animationSpeedFactor": HyprlandService.animationSpeedFactor,
                "niriShellAnimationSpeed": niriShellAnimationSpeed,
                "niriShellShadow": niriShellShadow,
                "niriShellShadowRange": niriShellShadowRange,
                "niriShellShadowSpread": niriShellShadowSpread,
                "weatherLocation": settingsService.weatherLocation,
                "temperatureUnit": settingsService.temperatureUnit,
                "githubUsername": settingsService.githubUsername,
                "dashboardAvatar": settingsService.dashboardAvatar,
                "dashboardBanner": settingsService.dashboardBanner,
                "avatarCrop": settingsService.avatarCrop,
                "bannerCrop": settingsService.bannerCrop,
                "customProfileImages": settingsService.customProfileImages,
                "profileNameSource": settingsService.profileNameSource,
                "profileName": settingsService.profileName,
                "profileBioSource": settingsService.profileBioSource,
                "profileBio": settingsService.profileBio,
                "githubToken": settingsService.githubToken,
                "musicPlayer": settingsService.musicPlayer,
                "musicPlayerCommand": settingsService.musicPlayerCommand,
                "launcherBrowser": settingsService.launcherBrowser,
                "launcherFrequentApps": settingsService.launcherFrequentApps,
                "launcherLaunchCounts": settingsService.launcherLaunchCounts,
                "nightLightActive": DisplayProfileService.nightLightActive,
                "caffeineActive": DisplayProfileService.caffeineActive,
                "gameModeActive": DisplayProfileService.gameModeActive,
                "nightLightTemperature": DisplayProfileService.nightLightTemperature,
                "keyboardLayout": HyprlandService.keyboardLayout,
                "wpAutoShuffle": HyprlandService.wpAutoShuffle,
                "wpShuffleInterval": HyprlandService.wpShuffleInterval,
                "wpEnableTransitions": HyprlandService.wpEnableTransitions,
                "wpTransitionType": HyprlandService.wpTransitionType,
                "wpTransitionDirection": HyprlandService.wpTransitionDirection,
                "wpTransitionEasing": HyprlandService.wpTransitionEasing,
                "wpTransitionStep": HyprlandService.wpTransitionStep,
                "wallpaperCrops": settingsService.wallpaperCrops,
                "wpResizeMode": HyprlandService.wpResizeMode,
                "micMuted": AudioService.micMuted,
                "micVolume": AudioService.micVolume,
                "quoteCategory": settingsService.quoteCategory,
                "fontFamily": settingsService.fontFamily,
                "fontScale": settingsService.fontScale,
                "kittyFontFamily": settingsService.kittyFontFamily,
                "hyprScale": settingsService.hyprScale,
                "clock24h": settingsService.clock24h,
                "clockSeconds": settingsService.clockSeconds,
                "desktopWidgetsEnabled": settingsService.desktopWidgetsEnabled,
                "desktopClockAppearance": settingsService.desktopClockAppearance,
                "desktopClockEnabled": settingsService.desktopClockEnabled,
                "desktopClockPositions": settingsService.desktopClockPositions,
                "desktopMusicAppearance": settingsService.desktopMusicAppearance,
                "desktopMusicEnabled": settingsService.desktopMusicEnabled,
                "desktopMusicPositions": settingsService.desktopMusicPositions,
                "desktopSystemAppearance": settingsService.desktopSystemAppearance,
                "desktopSystemEnabled": settingsService.desktopSystemEnabled,
                "desktopSystemPositions": settingsService.desktopSystemPositions,
                "desktopGithubAppearance": settingsService.desktopGithubAppearance,
                "desktopGithubEnabled": settingsService.desktopGithubEnabled,
                "desktopGithubPositions": settingsService.desktopGithubPositions,
                "desktopFetchAppearance": settingsService.desktopFetchAppearance,
                "desktopFetchEnabled": settingsService.desktopFetchEnabled,
                "desktopFetchPositions": settingsService.desktopFetchPositions,
                "desktopWeatherAppearance": settingsService.desktopWeatherAppearance,
                "desktopWeatherEnabled": settingsService.desktopWeatherEnabled,
                "desktopWeatherPositions": settingsService.desktopWeatherPositions,
                "desktopTasksAppearance": settingsService.desktopTasksAppearance,
                "desktopTasksEnabled": settingsService.desktopTasksEnabled,
                "desktopTasksPositions": settingsService.desktopTasksPositions,
                "desktopCavaAppearance": settingsService.desktopCavaAppearance,
                "desktopCavaEnabled": settingsService.desktopCavaEnabled,
                "clockShowDate": settingsService.clockShowDate,
                "cursorTheme": settingsService.cursorTheme,
                "cursorSize": settingsService.cursorSize,
                "barShowApp": barShowApp,
                "barShowMeters": barShowMeters,
                "barShowSecondary": barShowSecondary,
                "barStyle": settingsService.barStyle,
                "islandRightMode": settingsService.islandRightMode,
                "islandShowWorkspaces": settingsService.islandShowWorkspaces,
                "islandShowTray": settingsService.islandShowTray,
                "islandSinglePill": settingsService.islandSinglePill,
                "workspaceStyle": settingsService.workspaceStyle,
                "numberOfWorkspaces": settingsService.numberOfWorkspaces
            };
            // Only public display preferences belong in the shared greeter cache.
            let sddmData = {
                "fontFamily": settingsService.fontFamily,
                "fontScale": settingsService.fontScale,
                "clock24h": settingsService.clock24h
            };
            settingsSaver.running = false;
            // The file holds the GitHub token, so it is created with a
            // restrictive umask instead of being tightened afterwards. The
            // umask applies to the temporary file as well, so the token is
            // never readable by another user, not even for an instant.
            settingsSaver.command = ["sh", "-c", "umask 077 && mkdir -p ~/.cache/quickshell && cat << 'EOF' > ~/.cache/quickshell/settings_prefs.json.tmp
" + JSON.stringify(data) + "
EOF
mv -f ~/.cache/quickshell/settings_prefs.json.tmp ~/.cache/quickshell/settings_prefs.json
chmod 600 ~/.cache/quickshell/settings_prefs.json
if ! grep -qxF sddm \"$HOME/.config/minflair/preferences.conf\" 2>/dev/null; then
  umask 022 && mkdir -p /var/tmp/sddm-theme
  cat << 'EOF' > /var/tmp/sddm-theme/settings_prefs.json.tmp
" + JSON.stringify(sddmData) + "
EOF
  mv -f /var/tmp/sddm-theme/settings_prefs.json.tmp /var/tmp/sddm-theme/settings_prefs.json
  chmod 644 /var/tmp/sddm-theme/settings_prefs.json || true
fi"];
            settingsSaver.running = true;
        }
    }

    Process {
        id: settingsLoader

        command: ["cat", Quickshell.env("HOME") + "/.cache/quickshell/settings_prefs.json"]
        onExited: function(exitCode) {
            if (exitCode === 0) {
                let raw = settingsOutput.text ? settingsOutput.text.trim() : "";
                if (raw.length > 0) {
                    try {
                        let prefs = JSON.parse(raw);
                        if (prefs.powerProfile !== undefined) {
                            SystemInfoService.powerProfile = prefs.powerProfile;
                            SystemInfoService.applyProfile(prefs.powerProfile);
                        } else {
                            SystemInfoService.applyProfile("balanced");
                        }
                        if (prefs.performanceInterval !== undefined)
                            SystemInfoService.performanceInterval = prefs.performanceInterval;

                        if (prefs.packageManagerChecksEnabled !== undefined)
                            UpdateService.packageManagerChecksEnabled = prefs.packageManagerChecksEnabled;

                        if (prefs.packageManagerCheckInterval !== undefined)
                            UpdateService.packageManagerCheckInterval = prefs.packageManagerCheckInterval;

                        if (prefs.clipboardMaxItems !== undefined)
                            settingsService.clipboardMaxItems = prefs.clipboardMaxItems;

                        if (prefs.animationSpeedFactor !== undefined)
                            HyprlandService.animationSpeedFactor = prefs.animationSpeedFactor;

                        if (prefs.niriShellAnimationSpeed !== undefined)
                            settingsService.niriShellAnimationSpeed = prefs.niriShellAnimationSpeed;

                        if (prefs.niriShellShadow !== undefined)
                            settingsService.niriShellShadow = prefs.niriShellShadow;

                        if (prefs.niriShellShadowRange !== undefined)
                            settingsService.niriShellShadowRange = prefs.niriShellShadowRange;

                        if (prefs.niriShellShadowSpread !== undefined)
                            settingsService.niriShellShadowSpread = prefs.niriShellShadowSpread;

                        settingsService.weatherLocation = prefs.weatherLocation ?? null;
                        settingsService.temperatureUnit = ["system", "fahrenheit"].includes(prefs.temperatureUnit) ? prefs.temperatureUnit : "celsius";
                        if (prefs.githubUsername !== undefined)
                            settingsService.githubUsername = prefs.githubUsername;

                        if (typeof prefs.dashboardAvatar === "string")
                            settingsService.dashboardAvatar = prefs.dashboardAvatar;

                        if (typeof prefs.dashboardBanner === "string")
                            settingsService.dashboardBanner = prefs.dashboardBanner;

                        settingsService.avatarCrop = prefs.avatarCrop || {
                        };
                        settingsService.bannerCrop = prefs.bannerCrop || {
                        };
                        settingsService.customProfileImages = prefs.customProfileImages || {
                        };
                        if (typeof prefs.profileNameSource === "string")
                            settingsService.profileNameSource = prefs.profileNameSource;

                        if (typeof prefs.profileName === "string")
                            settingsService.profileName = prefs.profileName;

                        if (typeof prefs.profileBioSource === "string")
                            settingsService.profileBioSource = prefs.profileBioSource;

                        if (typeof prefs.profileBio === "string")
                            settingsService.profileBio = prefs.profileBio;

                        if (prefs.githubToken !== undefined)
                            settingsService.githubToken = prefs.githubToken;

                        if (prefs.musicPlayer !== undefined)
                            settingsService.musicPlayer = prefs.musicPlayer;

                        if (prefs.musicPlayerCommand !== undefined)
                            settingsService.musicPlayerCommand = prefs.musicPlayerCommand;

                        settingsService.launcherFrequentApps = prefs.launcherFrequentApps === true;
                        settingsService.launcherLaunchCounts = settingsService.launcherFrequentApps ? (prefs.launcherLaunchCounts || {
                        }) : {
                        };
                        if (prefs.launcherBrowser !== undefined)
                            settingsService.launcherBrowser = prefs.launcherBrowser;

                        if (prefs.nightLightActive !== undefined)
                            DisplayProfileService.nightLightActive = prefs.nightLightActive;

                        if (prefs.caffeineActive !== undefined)
                            DisplayProfileService.caffeineActive = prefs.caffeineActive;

                        if (prefs.gameModeActive !== undefined)
                            DisplayProfileService.gameModeActive = prefs.gameModeActive;

                        if (prefs.nightLightTemperature !== undefined)
                            DisplayProfileService.nightLightTemperature = prefs.nightLightTemperature;

                        if (prefs.keyboardLayout !== undefined)
                            HyprlandService.keyboardLayout = prefs.keyboardLayout;

                        if (prefs.enabledKbLayouts !== undefined)
                            settingsService.enabledKbLayouts = prefs.enabledKbLayouts;

                        if (prefs.wpAutoShuffle !== undefined)
                            HyprlandService.wpAutoShuffle = prefs.wpAutoShuffle;

                        if (prefs.wpShuffleInterval !== undefined)
                            HyprlandService.wpShuffleInterval = prefs.wpShuffleInterval;

                        if (prefs.wpEnableTransitions !== undefined)
                            HyprlandService.wpEnableTransitions = prefs.wpEnableTransitions;

                        if (HyprlandService.wallpaperEffects.concat("random").includes(prefs.wpTransitionType))
                            HyprlandService.wpTransitionType = prefs.wpTransitionType;

                        if (HyprlandService.wallpaperDirections.concat("random").includes(prefs.wpTransitionDirection))
                            HyprlandService.wpTransitionDirection = prefs.wpTransitionDirection;

                        if (HyprlandService.wallpaperEasings.includes(prefs.wpTransitionEasing))
                            HyprlandService.wpTransitionEasing = prefs.wpTransitionEasing;

                        if (prefs.wpTransitionStep !== undefined)
                            HyprlandService.wpTransitionStep = prefs.wpTransitionStep;

                        settingsService.wallpaperCrops = prefs.wallpaperCrops || {
                        };
                        if (prefs.wpResizeMode !== undefined)
                            HyprlandService.wpResizeMode = prefs.wpResizeMode;

                        // The microphone can appear after the settings were
                        // read, so the values are handed over and applied
                        // as soon as the device exists.
                        if (prefs.micVolume !== undefined || prefs.micMuted !== undefined)
                            AudioService.restoreMic(prefs.micVolume, prefs.micMuted);

                        if (prefs.quoteCategory !== undefined)
                            settingsService.quoteCategory = prefs.quoteCategory;

                        if (prefs.fontFamily !== undefined)
                            settingsService.fontFamily = prefs.fontFamily;

                        if (prefs.fontScale !== undefined)
                            settingsService.fontScale = prefs.fontScale;

                        if (prefs.kittyFontFamily !== undefined)
                            settingsService.kittyFontFamily = prefs.kittyFontFamily;

                        if (prefs.hyprScale !== undefined) {
                            settingsService.hyprScale = prefs.hyprScale;
                            hyprScaleApplyProc.running = true;
                        }
                        if (prefs.clock24h !== undefined)
                            settingsService.clock24h = prefs.clock24h;

                        if (prefs.clockSeconds !== undefined)
                            settingsService.clockSeconds = prefs.clockSeconds;

                        if (Object.keys(prefs).some(key => key.startsWith("desktop"))) {
                            settingsService.desktopWidgetsEnabled = prefs.desktopWidgetsEnabled === true;
                            settingsService.loadDesktopClock(prefs);
                            settingsService.desktopMusicEnabled = prefs.desktopMusicEnabled === true;
                            settingsService.desktopMusicPositions = prefs.desktopMusicPositions ?? {};
                            settingsService.desktopMusicAppearance = prefs.desktopMusicAppearance ?? {};
                            settingsService.desktopSystemEnabled = prefs.desktopSystemEnabled === true;
                            settingsService.desktopSystemPositions = prefs.desktopSystemPositions ?? {};
                            settingsService.desktopSystemAppearance = prefs.desktopSystemAppearance ?? {};
                            settingsService.desktopGithubEnabled = prefs.desktopGithubEnabled === true;
                            settingsService.desktopGithubPositions = prefs.desktopGithubPositions ?? {};
                            settingsService.desktopGithubAppearance = prefs.desktopGithubAppearance ?? {};
                            settingsService.desktopFetchEnabled = prefs.desktopFetchEnabled === true;
                            settingsService.desktopFetchPositions = prefs.desktopFetchPositions ?? {};
                            settingsService.desktopFetchAppearance = prefs.desktopFetchAppearance ?? {};
                            settingsService.desktopWeatherEnabled = prefs.desktopWeatherEnabled === true;
                            settingsService.desktopWeatherPositions = prefs.desktopWeatherPositions ?? {};
                            settingsService.desktopWeatherAppearance = prefs.desktopWeatherAppearance ?? {};
                            settingsService.desktopTasksEnabled = (prefs.desktopTasksEnabled ?? prefs.desktopNotesEnabled) === true;
                            settingsService.desktopTasksPositions = prefs.desktopTasksPositions ?? prefs.desktopNotesPositions ?? {};
                            settingsService.desktopTasksAppearance = prefs.desktopTasksAppearance ?? prefs.desktopNotesAppearance ?? {};
                            settingsService.desktopCavaEnabled = prefs.desktopCavaEnabled === true;
                            settingsService.desktopCavaAppearance = prefs.desktopCavaAppearance ?? {};
                            settingsService.desktopClockEnabled = prefs.desktopClockEnabled === true;
                            settingsService.desktopClockPositions = prefs.desktopClockPositions ?? {};
                        } else {
                            settingsService.useDefaultDesktop();
                        }
                        if (prefs.clockShowDate !== undefined)
                            settingsService.clockShowDate = prefs.clockShowDate;

                        if (prefs.cursorTheme !== undefined)
                            settingsService.cursorTheme = prefs.cursorTheme;

                        if (prefs.cursorSize !== undefined)
                            settingsService.cursorSize = prefs.cursorSize;

                        applyCursor(settingsService.cursorTheme, settingsService.cursorSize);
                        applyFont(settingsService.fontFamily, Math.round(10 * settingsService.fontScale));
                        applyKittyFont(settingsService.kittyFontFamily);
                        if (prefs.barShowApp !== undefined)
                            barShowApp = prefs.barShowApp;

                        if (prefs.barShowMeters !== undefined)
                            barShowMeters = prefs.barShowMeters;

                        if (prefs.barShowSecondary !== undefined)
                            barShowSecondary = prefs.barShowSecondary === true;

                        if (prefs.barStyle !== undefined) {
                            if (["island", "edge"].includes(prefs.barStyle))
                                settingsService.barStyle = prefs.barStyle;
                            else
                                settingsService.barStyle = "convex";
                        }
                        if (prefs.islandRightMode !== undefined)
                            settingsService.islandRightMode = prefs.islandRightMode;

                        if (prefs.islandShowWorkspaces !== undefined)
                            settingsService.islandShowWorkspaces = prefs.islandShowWorkspaces;

                        if (prefs.islandShowTray !== undefined)
                            settingsService.islandShowTray = prefs.islandShowTray;

                        if (prefs.islandSinglePill !== undefined)
                            settingsService.islandSinglePill = prefs.islandSinglePill;

                        if (["kanji", "numbers", "dots"].includes(prefs.workspaceStyle))
                            settingsService.workspaceStyle = prefs.workspaceStyle;

                        if (prefs.numberOfWorkspaces !== undefined)
                            settingsService.numberOfWorkspaces = prefs.numberOfWorkspaces;

                    } catch (e) {
                        console.error("Error loading settings: " + e);
                        SystemInfoService.applyProfile("balanced");
                    }
                } else {
                    settingsService.useDefaultDesktop();
                    SystemInfoService.applyProfile("balanced");
                    settingsService.saveSettings();
                    // An empty file is handled like a missing one, so the
                    // cursor theme and the fonts are applied either way.
                    settingsService.applyCursor(settingsService.cursorTheme, settingsService.cursorSize);
                    settingsService.applyFont(settingsService.fontFamily, Math.round(10 * settingsService.fontScale));
                    settingsService.applyKittyFont(settingsService.kittyFontFamily);
                }
            } else {
                settingsService.useDefaultDesktop();
                SystemInfoService.applyProfile("balanced");
                settingsService.saveSettings();
                settingsService.applyCursor(settingsService.cursorTheme, settingsService.cursorSize);
                settingsService.applyFont(settingsService.fontFamily, Math.round(10 * settingsService.fontScale));
                settingsService.applyKittyFont(settingsService.kittyFontFamily);
            }
            settingsService.settingsLoaded = true;
            // Older preferences can contain an active layout removed from the list.
            HyprlandService.ensureEnabledLayout();
            settingsService.syncLauncherBrowser();
            HyprlandService.triggerStartupTimer();
        }

        stdout: StdioCollector {
            id: settingsOutput
        }

    }

    Process {
        id: settingsSaver

        onExited: (code) => {
            if (code === 0)
                settingsService.syncLoginAvatar();

        }
    }

    Process {
        id: avatarExporter

        command: ["python3", Quickshell.shellDir + "/Scripts/theme/sddm_avatar.py"]
        onExited: (code) => {
            if (code !== 0) {
                settingsService.lastLoginAvatar = "";
                console.warn("Could not update the SDDM avatar");
            } else {
                settingsService.syncLoginAvatar();
            }
        }
    }

    Process {
        id: aurHelperProc

        command: ["python3", Quickshell.shellDir + "/Scripts/aur_helper.py"]

        stdout: SplitParser {
            onRead: (data) => {
                let value = data.trim();
                if (value === "yay" || value === "paru")
                    settingsService.aurHelper = value;

            }
        }

    }

    Process {
        id: browsersProc

        command: ["python3", Quickshell.shellDir + "/Modules/Launcher/scripts/get_browsers.py"]
        onExited: function(exitCode) {
            if (exitCode !== 0)
                return ;

            try {
                let parsed = JSON.parse(browsersOutput.text ? browsersOutput.text.trim() : "[]");
                if (Array.isArray(parsed)) {
                    settingsService.availableBrowsers = parsed;
                    settingsService.syncLauncherBrowser();
                }
            } catch (e) {
                console.error("Error parsing browsers JSON: " + e);
            }
        }

        stdout: StdioCollector {
            id: browsersOutput
        }

    }

    Process {
        id: hyprScaleApplyProc

        command: ["sh", "-c", "\"$1\" \"$2\"", "minflair-hypr-scale", Quickshell.shellDir + "/Scripts/system/hypr_scale.sh", "" + settingsService.hyprScale]
    }

    Process {
        id: applyCursorProc
    }

    Process {
        id: applyFontProc
    }

    Process {
        id: applyKittyFontProc
    }

}
