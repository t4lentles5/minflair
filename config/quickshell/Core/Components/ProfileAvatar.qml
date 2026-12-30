import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: avatarWrapper

    property bool editing: false
    property bool mediaEnabled: true
    property bool preloadMedia: false

    signal clicked()

    implicitWidth: PanelMetrics.profileAvatarSize
    implicitHeight: width

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        antialiasing: true
        scale: avatarHover.hovered ? Constants.controlHoverScale : 1

        gradient: Gradient {
            GradientStop {
                position: 0
                color: Theme.accent
            }

            GradientStop {
                position: 1
                color: Theme.accentComplementary
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: Constants.animFast
                easing.type: Easing.OutQuad
            }

        }

    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: Constants.size3Xs
        radius: width / 2
        antialiasing: true
        color: Theme.opaqueBg
    }

    ThemedText {
        anchors.centerIn: parent
        text: ProfileService.displayName.charAt(0).toUpperCase()
        customSize: Constants.size2Xl
        font.bold: true
        visible: avatar.status !== Image.Ready
    }

    ProfileMedia {
        id: avatar

        preloadMedia: avatarWrapper.preloadMedia
        playbackActive: avatarWrapper.visible && avatarWrapper.mediaEnabled
        anchors.fill: parent
        anchors.margins: Constants.size2Xs
        kind: "avatar"
        fallback: SettingsService.dashboardAvatar === "github" ? "" : ProfileService.systemAvatar
        crop: SettingsService.avatarCrop
        visible: status === Image.Ready
        layer.enabled: true

        layer.effect: MultiEffect {
            maskEnabled: true
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1

            maskSource: ShaderEffectSource {
                visible: false
                hideSource: true
                smooth: true

                sourceItem: Rectangle {
                    width: avatar.width
                    height: avatar.height
                    radius: width / 2
                    antialiasing: true
                    color: Theme.white
                }

            }

        }

    }

    HoverHandler {
        id: avatarHover

        cursorShape: Qt.PointingHandCursor
    }

    ProfileEditBadge {
        anchors.centerIn: parent
        visible: avatarWrapper.editing
        opacity: avatarHover.hovered ? 1 : 0
    }

    TapHandler {
        gesturePolicy: TapHandler.WithinBounds
        onTapped: avatarWrapper.clicked()
    }

}
