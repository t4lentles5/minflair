import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

AppContainer {
    enabled: SettingsService.settingsLoaded

    ProfileCard {
        id: preview

        Layout.fillWidth: true
        editing: true
        onImageClicked: (kind) => {
            if (!ProfileService.busy)
                ProfileService.choose(kind);

        }
    }

    Connections {
        function onPicked(kind, uri, ratio) {
            editor.start(kind, uri, ratio);
        }

        target: ProfileService
    }

    ImageCropEditor {
        id: editor

        property string kind: "avatar"
        property string pendingUri

        function start(target, uri, ratio) {
            kind = target;
            pendingUri = uri;
            if (uri && Math.abs(ratio / aspectRatio - 1) < 0.005) {
                ProfileService.saveImage(kind, uri, {
                });
                return ;
            }
            const current = circular ? ProfileService.avatar : ProfileService.banner;
            const crop = circular ? SettingsService.avatarCrop : SettingsService.bannerCrop;
            edit(uri || current, uri ? {
            } : crop);
        }

        title: circular ? "Adjust photo" : "Adjust banner"
        circular: kind === "avatar"
        aspectRatio: circular ? 1 : Math.max(1, preview.width / preview.coverHeight)
        onApplied: (crop) => {
            if (pendingUri)
                ProfileService.saveImage(kind, pendingUri, crop);
            else
                ProfileService.select(kind, circular ? SettingsService.dashboardAvatar : SettingsService.dashboardBanner, crop);
        }
    }

    ThemedText {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
        text: "Changes are saved locally and won't change your GitHub account."
    }

    ProfileImageSetting {
        kind: "banner"
        onAdjustRequested: editor.start(kind, "", 0)
    }

    ProfileImageSetting {
        kind: "avatar"
        onAdjustRequested: editor.start(kind, "", 0)
    }

    AppGroup {
        title: "Profile details"
        icon: "pencil"

        ProfileField {
            label: "Display name"
            source: SettingsService.profileNameSource
            choices: [{
                "label": "GitHub",
                "value": "auto"
            }, {
                "label": "System",
                "value": "system"
            }, {
                "label": "Custom",
                "value": "custom"
            }]
            value: SettingsService.profileName
            placeholder: ProfileService.systemName
            onSelected: (choice) => {
                SettingsService.profileNameSource = choice;
                SettingsService.saveSettings();
            }
            onEdited: (value) => {
                SettingsService.profileName = value;
                SettingsService.saveSettings();
            }
        }

        ProfileField {
            label: "Bio"
            source: SettingsService.profileBioSource
            choices: [{
                "label": "GitHub",
                "value": "github"
            }, {
                "label": "Hidden",
                "value": "hidden"
            }, {
                "label": "Custom",
                "value": "custom"
            }]
            value: SettingsService.profileBio
            placeholder: "Write a short bio"
            onSelected: (choice) => {
                SettingsService.profileBioSource = choice;
                SettingsService.saveSettings();
            }
            onEdited: (value) => {
                SettingsService.profileBio = value;
                SettingsService.saveSettings();
            }
        }

    }

    ThemedButton {
        Layout.alignment: Qt.AlignRight
        text: "Reset profile to defaults"
        disabled: ProfileService.busy
        onClicked: ProfileService.reset()
    }

}
