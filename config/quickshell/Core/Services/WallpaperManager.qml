import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Services
pragma Singleton

QtObject {
    id: root

    property string currentWallpaperPath: ""
    readonly property string directory: Quickshell.env("HOME") + "/Pictures/Wallpapers/"
    readonly property string displayPath: pendingPath || currentWallpaperPath
    readonly property bool animated: /\.(gif|webp|mp4|webm)$/i.test(currentWallpaperPath)
    readonly property string previewUrl: poster.url
    readonly property int transitionDuration: transitionStep >= 240 ? Constants.animFast : transitionStep >= 180 ? Constants.animNormal : transitionStep >= 120 ? Constants.animSlow : Constants.animExpressive
    property string pendingPath: ""
    property WallpaperPoster poster
    property string transitionType: HyprlandService.wpTransitionType
    property int transitionStep: HyprlandService.wpTransitionStep
    property string resizeMode: HyprlandService.wpResizeMode
    property bool enableTransitions: HyprlandService.wpEnableTransitions
    property bool autoShuffle: HyprlandService.wpAutoShuffle
    property int shuffleInterval: HyprlandService.wpShuffleInterval
    property Process wallpaperSaveProc
    property Process wallpaperLoader
    property Process randomWallpaperProc
    property Timer shuffleTimer

    signal wallpaperError(string message)

    function cropFor(path) {
        const saved = SettingsService.wallpaperCrops[path];
        if (saved && saved.x >= 0 && saved.x <= 1 && saved.y >= 0 && saved.y <= 1 && saved.zoom >= 1 && saved.zoom <= 4)
            return saved;

        return {
            "x": 0.5,
            "y": 0.5,
            "zoom": 1
        };
    }

    function saveCrop(path, crop) {
        if (!path)
            return ;

        const crops = Object.assign({
        }, SettingsService.wallpaperCrops);
        crops[path] = crop;
        SettingsService.wallpaperCrops = crops;
        SettingsService.saveSettings();
    }

    function requestWallpaper(path) {
        if (path)
            pendingPath = path === currentWallpaperPath ? "" : path;

    }

    // Commit once, after a renderer has decoded the new file successfully.
    function presented(path) {
        if (pendingPath === path) {
            commit(path);
            pendingPath = "";
        }
    }

    function failed(path) {
        if (path !== displayPath)
            return ;

        pendingPath = "";
        console.warn("Wallpaper could not be decoded:", path);
        root.wallpaperError("Could not load " + path.split("/").pop());
    }

    function commit(path) {
        currentWallpaperPath = path;
        saveCurrentWallpaper(path.startsWith(directory) ? path.slice(directory.length) : path);
    }

    function saveCurrentWallpaper(wallName) {
        wallpaperSaveProc.running = false;
        // The wallpaper name is passed as a positional argument and written with
        // printf, so quotes, newlines or shell metacharacters in a file name can
        // never break the command or inject code.
        // The SDDM cache is only written when the sddm component is enabled.
        wallpaperSaveProc.command = ["sh", "-c", "mkdir -p \"$HOME/.cache/quickshell\" && printf '%s' \"$1\" > \"$HOME/.cache/quickshell/current_wallpaper\" && if ! grep -qxF sddm \"$HOME/.config/minflair/preferences.conf\" 2>/dev/null; then mkdir -p /var/tmp/sddm-theme && printf '%s' \"$1\" > /var/tmp/sddm-theme/current_wallpaper; fi", "minflair-wallpaper", wallName];
        wallpaperSaveProc.running = true;
    }

    function shuffle() {
        randomWallpaperProc.running = false;
        randomWallpaperProc.running = true;
    }

    Component.onCompleted: {
        wallpaperLoader.running = true;
    }

    poster: WallpaperPoster {
        path: root.currentWallpaperPath
    }

    shuffleTimer: Timer {
        interval: root.shuffleInterval * 60000
        running: root.autoShuffle && !DisplayProfileService.gameModeActive
        repeat: true
        onTriggered: root.shuffle()
    }

    wallpaperSaveProc: Process {
        // Dynamic themes are applied after Theme saves the new palette.
        // Static themes still need to sync the wallpaper with SDDM.
        onExited: (code) => {
            if (code === 0 && !Theme.generateFromWallpaper)
                Theme.requestThemeApply();

        }
    }

    randomWallpaperProc: Process {
        command: ["bash", "-c", "find ~/Pictures/Wallpapers -maxdepth 2 -type f 2>/dev/null | grep -iE '\\.(jpg|jpeg|png|webp|gif|mp4|webm)$' | shuf -n 1"]
        onExited: function(exitCode) {
            if (exitCode === 0) {
                let path = randomWallOutput.text.trim();
                if (path)
                    root.requestWallpaper(path);

            }
        }

        stdout: StdioCollector {
            id: randomWallOutput
        }

    }

    wallpaperLoader: Process {
        command: ["sh", "-c", `
            saved=$(cat "$HOME/.cache/quickshell/current_wallpaper" 2>/dev/null)
            if [ -n "$saved" ]; then
                printf '%s' "$saved"
                exit 0
            fi

            # Seed the selector without replacing a user's existing image.
            mkdir -p "$1" && cp -n "$2" "$1/minflair.png"
            if [ -f "$1/minflair.png" ] && [ -r "$1/minflair.png" ]; then
                printf '%s' "minflair.png"
            else
                printf '%s' "$2"
            fi
            exit 2
        `, "minflair-load", root.directory, Quickshell.shellDir + "/assets/minflair.png"]
        onExited: function(exitCode) {
            const name = wallpaperLoaderOutput.text.trim();
            if (!name || root.currentWallpaperPath || root.pendingPath)
                return ;

            const path = name.startsWith("/") ? name : root.directory + name;
            if (exitCode === 0)
                root.currentWallpaperPath = path;
            else if (exitCode === 2)
                root.requestWallpaper(path);
        }

        stdout: StdioCollector {
            id: wallpaperLoaderOutput
        }

    }

}
