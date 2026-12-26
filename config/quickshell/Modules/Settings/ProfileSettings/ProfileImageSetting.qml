import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Settings.Components

AppGroup {
    id: root

    required property string kind
    readonly property bool avatar: kind === "avatar"
    readonly property string current: avatar ? SettingsService.dashboardAvatar : SettingsService.dashboardBanner
    readonly property string source: current.startsWith("file:///") ? "custom" : current
    readonly property string imageUrl: avatar ? ProfileService.avatar : ProfileService.banner

    signal adjustRequested()

    title: avatar ? "Profile photo" : "Banner"
    icon: avatar ? "profile" : "picture"
    showDividers: false
    contentSpacing: Constants.sizeSm

    SettingSegmented {
        label: "Source"
        enabled: !ProfileService.busy
        currentValue: root.source
        model: root.avatar ? [{
            "label": "Auto",
            "value": "auto"
        }, {
            "label": "GitHub",
            "value": "github",
            "enabled": !!GithubService.avatarUrl
        }, {
            "label": "System",
            "value": "system"
        }, {
            "label": "Custom",
            "value": "custom"
        }] : [{
            "label": "Wallpaper",
            "value": "wallpaper"
        }, {
            "label": "Custom",
            "value": "custom"
        }]
        onActivated: (value) => {
            return ProfileService.switchSource(root.kind, value);
        }
    }

    Flow {
        Layout.fillWidth: true
        Layout.preferredHeight: implicitHeight
        spacing: Constants.sizeXs

        ThemedButton {
            text: "Choose image or video…"
            icon: "picture"
            disabled: ProfileService.busy
            onClicked: ProfileService.choose(root.kind)
        }

        ThemedButton {
            text: "Adjust position…"
            disabled: ProfileService.busy || !root.imageUrl
            onClicked: root.adjustRequested()
        }

        ThemedButton {
            visible: !root.avatar && root.source === "wallpaper"
            text: "Change desktop wallpaper…"
            disabled: ProfileService.busy
            onClicked: {
                AppState.closeWidget("minflair_settings");
                AppState.openWidget("wallpaper");
            }
        }

    }

}
