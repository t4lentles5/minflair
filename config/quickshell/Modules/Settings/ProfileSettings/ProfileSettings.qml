import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Dashboard as DashboardModule

AppContainer {
    property alias preloadMedia: card.preloadMedia
    property alias mediaEnabled: card.mediaEnabled

    enabled: SettingsService.settingsLoaded

    Item {
        id: preview

        readonly property bool gaming: DisplayProfileService.gameModeActive
        readonly property size frame: gaming ? ProfileService.gamingFrame : ProfileService.verticalFrame
        readonly property bool measured: frame.width > 0 && (gaming || ProfileService.verticalStyle === SettingsService.barStyle)
        readonly property int defaultWidth: gaming ? PanelMetrics.profileCardWidth : PanelMetrics.dashboardColumnWidth + (SettingsService.barConvexMode ? Constants.sizeXs : 0)
        property size cardSize: Qt.size(PanelMetrics.dashboardColumnWidth, PanelMetrics.profileBannerHeight)
        readonly property real factor: Math.min(1, width / card.width)

        Layout.fillWidth: true
        implicitHeight: Math.ceil(card.implicitHeight * factor)

        DashboardModule.DashboardHeader {
            id: card

            anchors.horizontalCenter: parent.horizontalCenter
            transformOrigin: Item.Top
            scale: preview.factor
            width: preview.cardSize.width
            coverHeight: preview.cardSize.height
            editing: true
            onImageClicked: (kind) => {
                if (!ProfileService.busy)
                    ProfileService.choose(kind);

            }
        }

        // Keep the decoder size stable while another tab changes the bar style.
        Binding on cardSize {
            when: preview.visible
            value: preview.measured ? preview.frame : Qt.size(preview.defaultWidth, PanelMetrics.profileBannerHeight)
            restoreMode: Binding.RestoreNone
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
        aspectRatio: circular ? 1 : card.width / card.bannerHeight
        frameOverlay: circular ? null : avatarOverlay
        onApplied: (crop) => {
            if (pendingUri)
                ProfileService.saveImage(kind, pendingUri, crop);
            else
                ProfileService.select(kind, circular ? SettingsService.dashboardAvatar : SettingsService.dashboardBanner, crop);
        }

        Component {
            id: avatarOverlay

            Item {
                ProfileAvatar {
                    x: Constants.sizeLg * parent.width / card.width
                    width: PanelMetrics.profileAvatarSize * parent.width / card.width
                    y: parent.height - height / 2
                }

            }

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
