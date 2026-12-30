import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    property int coverHeight: PanelMetrics.profileBannerHeight
    readonly property real bannerHeight: cover.height
    property bool editing: false
    property bool mediaEnabled: true
    property bool preloadMedia: false
    property alias trailing: details.data

    signal imageClicked(string kind)

    implicitWidth: PanelMetrics.profileCardWidth
    implicitHeight: details.y + details.height

    HoverHandler {
        id: profileHover
    }

    ProfileBanner {
        id: cover

        width: parent.width
        height: root.coverHeight
        editing: root.editing
        mediaEnabled: root.mediaEnabled
        preloadMedia: root.preloadMedia
        showBadge: profileHover.hovered
        onClicked: root.imageClicked("banner")
    }

    RowLayout {
        id: details

        y: avatarWrapper.y + avatarWrapper.height + Constants.sizeXs
        height: implicitHeight
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Constants.sizeLg
        anchors.rightMargin: Constants.sizeLg
        spacing: Constants.sizeMd

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Constants.size2Xs

            ThemedText {
                Layout.fillWidth: true
                text: ProfileService.displayName
                textFormat: Text.PlainText
                font.bold: true
                customSize: Constants.sizeLg
                elide: Text.ElideRight
            }

            ThemedText {
                Layout.fillWidth: true
                visible: text.length > 0
                text: ProfileService.bio
                textFormat: Text.PlainText
                elide: Text.ElideRight
            }

            ThemedText {
                Layout.fillWidth: true
                text: SystemInfoService.longDate
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                elide: Text.ElideRight
            }

        }

    }

    ProfileAvatar {
        id: avatarWrapper

        x: Constants.sizeLg
        y: cover.height - height / 2
        editing: root.editing
        mediaEnabled: root.mediaEnabled
        preloadMedia: root.preloadMedia
        onClicked: root.imageClicked("avatar")
    }

}
