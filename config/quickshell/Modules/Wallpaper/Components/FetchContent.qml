import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

ColumnLayout {
    id: root

    required property string style
    required property var widget
    property bool preview: false
    readonly property bool banner: widget.bannerFor(style)
    readonly property bool named: widget.showName && ProfileService.displayName !== ""
    readonly property int avatarSize: banner ? 64 : style === "Minimal" ? Constants.size4Xl : Constants.size5Xl

    width: (style === "Detailed" ? 360 : style === "Minimal" ? 264 : 300) * SettingsService.fontScale
    spacing: Constants.sizeXs

    Loader {
        Layout.fillWidth: true
        Layout.preferredHeight: width / 3
        active: root.banner
        visible: active

        sourceComponent: ProfileBanner {
            enabled: false
            mediaEnabled: !root.preview
            radius: Math.min(Constants.panelCardRadius, root.widget.rounding)
        }

    }

    RowLayout {
        visible: root.widget.showAvatar || root.named || root.widget.showPalette
        Layout.fillWidth: true
        spacing: Constants.sizeXs

        Loader {
            active: root.widget.showAvatar
            visible: active
            Layout.preferredWidth: root.avatarSize
            Layout.preferredHeight: root.avatarSize
            Layout.topMargin: root.banner ? -root.avatarSize / 2 - root.spacing : 0
            Layout.leftMargin: root.banner ? Constants.sizeXs : 0
            Layout.alignment: Qt.AlignTop

            sourceComponent: ProfileAvatar {
                enabled: false
                mediaEnabled: !root.preview
            }

        }

        ThemedText {
            Layout.fillWidth: true
            text: root.named ? ProfileService.displayName : ""
            textFormat: Text.PlainText
            customSize: Constants.sizeLg
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Row {
            visible: root.widget.showPalette
            spacing: Constants.size2Xs

            Repeater {
                model: [Theme.fg, Theme.muted, Theme.accent, Theme.accentComplementary]

                Rectangle {
                    required property color modelData

                    width: Constants.sizeXs
                    height: width
                    radius: width / 2
                    color: modelData
                }

            }

        }

    }

    ThemedText {
        Layout.fillWidth: true
        visible: text.length > 0
        text: ProfileService.bio
        textFormat: Text.PlainText
        customSize: root.style === "Minimal" ? Constants.sizeSm : Constants.sizeMd
        wrapMode: Text.Wrap
        opacity: Constants.secondaryTextOpacity
    }

}
