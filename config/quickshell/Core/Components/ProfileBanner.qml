import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Core.Components
import qs.Core.Services

Rectangle {
    id: cover

    property bool editing: false
    property bool mediaEnabled: true
    property bool preloadMedia: false
    property bool showBadge: false

    signal clicked()

    radius: Constants.panelCardRadius
    color: Theme.bgSecondary
    layer.enabled: true

    Item {
        anchors.fill: parent
        scale: !cover.editing && coverHover.hovered ? Constants.profileBannerHoverScale : 1

        ProfileMedia {
            id: wallpaper

            anchors.fill: parent
            kind: "banner"
            preloadMedia: cover.preloadMedia
            playbackActive: cover.visible && cover.mediaEnabled
            fallback: ProfileService.wallpaper
            crop: SettingsService.bannerCrop
            opacity: status === Image.Ready ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Constants.animNormal
                }

            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: Constants.animNormal
                easing.type: Easing.OutCubic
            }

        }

    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: Constants.size4Xl

        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(Theme.bg, 0)
            }

            GradientStop {
                position: 1
                color: Qt.alpha(Theme.bg, Theme.isDark ? Constants.secondaryTextOpacity : 1 - Constants.secondaryTextOpacity)
            }

        }

    }

    Rectangle {
        anchors.fill: parent
        radius: cover.radius
        color: Qt.alpha(Theme.bg, 0)
        border.width: Constants.hairline
        border.color: Theme.border
        antialiasing: true
    }

    HoverHandler {
        id: coverHover

        cursorShape: Qt.PointingHandCursor
    }

    ProfileEditBadge {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Constants.sizeXs
        icon: cover.editing ? "picture" : "pencil"
        opacity: cover.showBadge ? 1 : 0
    }

    TapHandler {
        onTapped: cover.clicked()
    }

    layer.effect: MultiEffect {
        maskEnabled: true
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1

        maskSource: ShaderEffectSource {
            smooth: true
            visible: false
            hideSource: true

            sourceItem: Rectangle {
                width: cover.width
                height: cover.height
                radius: cover.radius
                antialiasing: true
                color: Theme.white
            }

        }

    }

}
