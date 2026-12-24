import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core.Services
pragma Singleton

Item {
    id: root

    // Keep the last measured frame even when the dashboard loader closes.
    property size verticalFrame
    property size gamingFrame
    property string verticalStyle

    readonly property string systemName: Quickshell.env("USER") || ""
    readonly property string displayName: {
        switch (SettingsService.profileNameSource) {
        case "custom":
            return SettingsService.profileName.trim() || systemName;
        case "system":
            return systemName;
        default:
            return GithubService.username || systemName;
        }
    }
    readonly property string bio: {
        switch (SettingsService.profileBioSource) {
        case "custom":
            return SettingsService.profileBio.trim();
        case "hidden":
            return "";
        default:
            return GithubService.bio;
        }
    }
    readonly property string systemAvatar: "file://" + Quickshell.env("HOME") + "/.face"
    readonly property string defaultAvatar: GithubService.avatarUrl || systemAvatar
    readonly property string wallpaper: WallpaperManager.previewUrl
    readonly property string avatar: {
        const choice = SettingsService.dashboardAvatar;
        if (choice.startsWith("file:///"))
            return choice;

        if (choice === "system")
            return systemAvatar;

        if (choice === "github")
            return GithubService.avatarUrl;

        return defaultAvatar;
    }
    readonly property string banner: SettingsService.dashboardBanner.startsWith("file:///") ? SettingsService.dashboardBanner : wallpaper
    readonly property bool busy: picker.running || saver.running || !SettingsService.settingsLoaded

    signal picked(string kind, string uri, real ratio)

    function reset() {
        SettingsService.profileNameSource = "auto";
        SettingsService.profileBioSource = "github";
        SettingsService.profileName = "";
        SettingsService.profileBio = "";
        SettingsService.avatarCrop = {};
        SettingsService.bannerCrop = {};
        SettingsService.customProfileImages = {};
        SettingsService.dashboardAvatar = "auto";
        SettingsService.dashboardBanner = "wallpaper";
        SettingsService.saveSettings();
    }

    function switchSource(kind, source) {
        if (busy)
            return;
        const current = kind === "avatar" ? SettingsService.dashboardAvatar : SettingsService.dashboardBanner;
        if (source === "custom") {
            const saved = SettingsService.customProfileImages[kind];
            if (saved?.uri?.startsWith("file:///"))
                select(kind, saved.uri, saved.crop);
            else
                choose(kind);
            return;
        }

        // Keep the custom image and its framing when switching to a live source.
        if (current.startsWith("file:///")) {
            const images = Object.assign({}, SettingsService.customProfileImages);
            images[kind] = { uri: current, crop: kind === "avatar" ? SettingsService.avatarCrop : SettingsService.bannerCrop };
            SettingsService.customProfileImages = images;
        }
        select(kind, source);
    }

    function select(kind, value, crop = {}) {
        if (kind === "avatar") {
            SettingsService.dashboardAvatar = value;
            SettingsService.avatarCrop = crop;
        } else {
            SettingsService.dashboardBanner = value;
            SettingsService.bannerCrop = crop;
        }
        SettingsService.saveSettings();
    }

    // Multiple panels or screens can display different sizes of the same revision.
    property var previews: ({})

    function rememberPreview(original, key, uri) {
        if (original !== avatar && original !== banner)
            return;
        const current = {};
        for (const source of [avatar, banner]) {
            if (previews[source])
                current[source] = previews[source];
        }
        current[original] = Object.assign({}, current[original], { [key]: uri });
        previews = current;
    }

    function saveImage(kind, uri, crop) {
        if (saver.running || !SettingsService.settingsLoaded)
            return;
        saver.kind = kind;
        saver.crop = crop;
        saver.command = ["python3", Quickshell.shellDir + "/Core/Services/scripts/profile_image.py", kind, uri];
        saver.running = true;
    }

    Process {
        id: saver

        property string kind
        property var crop

        stdout: StdioCollector {
            onStreamFinished: {
                const uri = text.trim();
                if (uri.startsWith("file:///"))
                    root.select(saver.kind, uri, saver.crop);
            }
        }
        onExited: (code, status) => {
            if (code !== 0 || status !== 0)
                NotificationService.notify("Profile", "Could not save profile media. Your previous image was kept.");
        }
    }

    function choose(kind) {
        if (busy)
            return ;

        picker.kind = kind;
        picker.running = true;
    }

    Process {
        id: picker

        property string kind: "avatar"

        command: ["python3", Quickshell.shellDir + "/Core/Services/scripts/profile_image.py", kind]
        onExited: (code, status) => {
            if (code !== 0 || status !== 0)
                NotificationService.notify("Dashboard", "Could not save profile media. Choose a valid PNG, JPEG, WebP, GIF, MP4 or WebM file.");

        }

        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim())
                    return;
                const selection = JSON.parse(text);
                root.picked(picker.kind, selection.uri, selection.ratio);

            }
        }

    }

}
