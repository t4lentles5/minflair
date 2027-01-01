import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Core.Utils
import qs.Modules.Settings.Components

AppContainer {
    id: appearanceRoot

    property bool showingDark: true
    property var availableFonts: fontList("", currentFontName, ["Geist"])
    property var availableMonoFonts: fontList("", SettingsService.kittyFontFamily, [])
    property string currentFontName: SettingsService.fontFamily || "Geist"
    property int currentFontSize: Math.round(10 * SettingsService.fontScale) || 10

    function applyFont() {
        SettingsService.fontFamily = appearanceRoot.currentFontName;
        SettingsService.applyFont(appearanceRoot.currentFontName, appearanceRoot.currentFontSize);
    }

    // The integrated console reads the setting directly. Kitty uses font sync.
    function kittyFontDescription() {
        if (!ComponentService.isEnabled("font-sync"))
            return "Used by the integrated console. Enable font synchronization to also apply it to Kitty";

        if (!ComponentService.isEnabled("kitty"))
            return "Used by the integrated console. Enable the Kitty component to apply it there too";

        return "Font used by Kitty and the integrated console";
    }

    function applyDarkMode(isDark) {
        if (!Theme.generateFromWallpaper) {
            let t = Theme.themes[0];
            let scheme = isDark ? t.dark : t.light;
            Theme.applyScheme(scheme);
        } else {
            Theme.applyWallpaperTheme(isDark);
        }
    }

    function fontList(output, current, defaults) {
        const fonts = new Set(defaults);
        for (const line of output.split("\n")) {
            const family = line.trim();
            if (family)
                fonts.add(family);

        }
        const result = Array.from(fonts);
        if (current && !fonts.has(current))
            result.unshift(current);

        return result;
    }

    Component.onCompleted: showingDark = ColorUtils.isDark(Theme.bg)

    Connections {
        function onBgChanged() {
            appearanceRoot.showingDark = ColorUtils.isDark(Theme.bg);
        }

        target: Theme
    }

    Connections {
        function onFontFamilyChanged() {
            if (appearanceRoot.currentFontName !== SettingsService.fontFamily)
                appearanceRoot.currentFontName = SettingsService.fontFamily || "Geist";

        }

        function onFontScaleChanged() {
            appearanceRoot.currentFontSize = Math.round(10 * SettingsService.fontScale) || 10;
        }

        target: SettingsService
    }

    Process {
        id: fetchFontsProc

        command: ["sh", "-c", "fc-list : family | cut -d, -f1 | sort -u"]
        Component.onCompleted: running = true

        stdout: StdioCollector {
            onStreamFinished: appearanceRoot.availableFonts = appearanceRoot.fontList(text, appearanceRoot.currentFontName, ["Geist"])
        }

    }

    Process {
        id: fetchMonoFontsProc

        // A terminal needs a monospace font, so only those are offered.
        command: ["sh", "-c", "fc-list :spacing=100 family | cut -d, -f1 | sort -u"]
        Component.onCompleted: running = true

        stdout: StdioCollector {
            onStreamFinished: appearanceRoot.availableMonoFonts = appearanceRoot.fontList(text, SettingsService.kittyFontFamily, [])
        }

    }

    AppGroup {
        sentenceCaseTitle: true
        title: "Color Theme"
        icon: "color-palette"

        SettingToggle {
            label: "Dynamic Colors"
            description: "Use colors from your wallpaper"
            bindTarget: Theme
            bindProperty: "generateFromWallpaper"
            onToggled: (checked) => {
                // Use onToggled instead of onCheckedChanged so opening the page
                // (when Binding syncs checked from Theme) never re-runs theme generation.
                Theme.generateFromWallpaper = checked;
                if (checked) {
                    if (WallpaperManager.currentWallpaperPath !== "")
                        Theme.generateTheme(WallpaperManager.currentWallpaperPath);

                } else {
                    let t = Theme.themes[0];
                    let baseName = Theme.currentScheme.replace(" Light", "");
                    for (let i = 0; i < Theme.themes.length; i++) {
                        if (Theme.themes[i].name === baseName) {
                            t = Theme.themes[i];
                            break;
                        }
                    }
                    let scheme = appearanceRoot.showingDark ? t.dark : t.light;
                    Theme.applyScheme(scheme);
                }
            }
        }

        ColorVariantPicker {
            visible: Theme.generateFromWallpaper && Theme.wallpaperVariants.length > 1
            label: "Accent Color"
            description: "Choose an accent from the wallpaper"
            variants: Theme.wallpaperVariants
            currentIndex: Theme.wallpaperVariant
            onActivated: (index) => {
                Theme.selectWallpaperVariant(index);
            }
        }

        ThemedSelect {
            label: "Static Theme"
            visible: !Theme.generateFromWallpaper
            model: {
                let m = [];
                for (let i = 0; i < Theme.themes.length; i++) {
                    m.push(Theme.themes[i].name);
                }
                return m;
            }
            currentIndex: {
                let baseName = Theme.currentScheme.replace(" Light", "");
                let idx = -1;
                for (let i = 0; i < Theme.themes.length; i++) {
                    if (Theme.themes[i].name === baseName) {
                        idx = i;
                        break;
                    }
                }
                return idx !== -1 ? idx : 0;
            }
            onActivated: (index) => {
                let t = Theme.themes[index];
                let scheme = appearanceRoot.showingDark ? t.dark : t.light;
                Theme.applyScheme(scheme);
            }
        }

        SettingToggle {
            label: "Dark Mode"
            bindTarget: appearanceRoot
            bindProperty: "showingDark"
            onToggled: (checked) => {
                appearanceRoot.showingDark = checked;
                appearanceRoot.applyDarkMode(checked);
            }
        }

    }

    AppGroup {
        sentenceCaseTitle: true
        title: "Desktop Widgets"
        icon: "clock"

        SettingToggle {
            label: "Enable Desktop Widgets"
            description: "Turning this off hides all widgets and keeps your selection."
            bindTarget: SettingsService
            bindProperty: "desktopWidgetsEnabled"
        }

        SettingToggle {
            label: "Desktop Clock"
            description: "Show the time and date."
            enabled: SettingsService.desktopWidgetsEnabled
            bindTarget: SettingsService
            bindProperty: "desktopClockEnabled"
        }

        SettingToggle {
            label: "Music"
            description: "Show the current track and playback controls."
            enabled: SettingsService.desktopWidgetsEnabled
            bindTarget: SettingsService
            bindProperty: "desktopMusicEnabled"
        }

        SettingToggle {
            label: "System Monitor"
            description: "Show system resource usage."
            enabled: SettingsService.desktopWidgetsEnabled
            bindTarget: SettingsService
            bindProperty: "desktopSystemEnabled"
        }

        SettingToggle {
            label: "GitHub Contributions"
            description: "Show the full GitHub contribution calendar."
            enabled: SettingsService.desktopWidgetsEnabled
            bindTarget: SettingsService
            bindProperty: "desktopGithubEnabled"
        }

        SettingToggle {
            label: "System Fetch"
            description: "Show the distribution, kernel, window manager, uptime and packages."
            enabled: SettingsService.desktopWidgetsEnabled
            bindTarget: SettingsService
            bindProperty: "desktopFetchEnabled"
        }

        SettingToggle {
            label: "Weather"
            description: "Show current conditions and the forecast for your configured city."
            enabled: SettingsService.desktopWidgetsEnabled
            bindTarget: SettingsService
            bindProperty: "desktopWeatherEnabled"
        }

        SettingToggle {
            label: "Tasks"
            description: "Add tasks and check them off on the desktop."
            enabled: SettingsService.desktopWidgetsEnabled
            bindTarget: SettingsService
            bindProperty: "desktopTasksEnabled"
        }

        SettingToggle {
            label: "CAVA"
            description: "Visualize audio playback."
            enabled: SettingsService.desktopWidgetsEnabled
            bindTarget: SettingsService
            bindProperty: "desktopCavaEnabled"
        }

        ThemedButton {
            text: "Edit Desktop"
            disabled: DisplayProfileService.gameModeActive
            onClicked: AppState.editDesktop()
        }

    }

    AppGroup {
        sentenceCaseTitle: true
        title: "Fonts"
        icon: "font"

        ThemedSelect {
            id: fontSelect

            function updateSelection() {
                for (let i = 0; i < appearanceRoot.availableFonts.length; i++) {
                    if (appearanceRoot.availableFonts[i] === appearanceRoot.currentFontName) {
                        fontSelect.currentIndex = i;
                        return ;
                    }
                }
                fontSelect.currentIndex = 0;
            }

            label: "System Font"
            description: "Quickshell, GTK and Qt"
            comboWidth: 260
            searchable: true
            model: appearanceRoot.availableFonts
            Component.onCompleted: updateSelection()
            onModelChanged: updateSelection()
            onActivated: (index) => {
                let newFont = model[index];
                if (appearanceRoot.currentFontName !== newFont) {
                    appearanceRoot.currentFontName = newFont;
                    appearanceRoot.applyFont();
                }
            }

            Connections {
                function onCurrentFontNameChanged() {
                    fontSelect.updateSelection();
                }

                target: appearanceRoot
            }

        }

        ThemedSelect {
            id: kittyFontSelect

            function updateSelection() {
                for (let i = 0; i < appearanceRoot.availableMonoFonts.length; i++) {
                    if (appearanceRoot.availableMonoFonts[i] === SettingsService.kittyFontFamily) {
                        kittyFontSelect.currentIndex = i;
                        return ;
                    }
                }
                kittyFontSelect.currentIndex = 0;
            }

            label: "Terminal Font"
            description: appearanceRoot.kittyFontDescription()
            comboWidth: 260
            searchable: true
            model: appearanceRoot.availableMonoFonts
            Component.onCompleted: updateSelection()
            onModelChanged: updateSelection()
            onActivated: (index) => {
                let newFont = model[index];
                if (SettingsService.kittyFontFamily !== newFont) {
                    SettingsService.kittyFontFamily = newFont;
                    SettingsService.applyKittyFont(newFont);
                }
            }

            Connections {
                function onKittyFontFamilyChanged() {
                    kittyFontSelect.updateSelection();
                }

                target: SettingsService
            }

        }

        SettingSpinBox {
            label: "Global Font Scale"
            description: "Adjust text size across apps and terminals"
            from: 0.7
            to: 2.5
            stepSize: 0.05
            value: SettingsService.fontScale
            suffix: "x"
            decimals: 2
            onMoved: (val) => {
                let newSize = Math.round(10 * val);
                if (appearanceRoot.currentFontSize !== newSize) {
                    appearanceRoot.currentFontSize = newSize;
                    SettingsService.fontScale = val;
                    appearanceRoot.applyFont();
                } else {
                    SettingsService.fontScale = val;
                }
            }
        }

    }

}
