import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    property bool inlineProfile: false
    readonly property int coverHeight: Constants.size5Xl * 2 + Constants.sizeXs
    readonly property date now: visible ? SystemInfoService.currentTime : new Date()
    property bool editing: false
    property bool mediaEnabled: true
    property bool preloadMedia: false
    property alias trailing: details.data

    signal imageClicked(string kind)

    implicitWidth: Constants.profileCardWidth
    implicitHeight: inlineProfile ? coverHeight + Constants.sizeXs + details.height : details.y + details.height

    HoverHandler {
        id: profileHover
    }

    ProfileBanner {
        id: cover

        width: parent.width
        height: root.coverHeight + (root.inlineProfile ? Math.max(0, root.height - root.implicitHeight) : 0)
        editing: root.editing
        mediaEnabled: root.mediaEnabled
        preloadMedia: root.preloadMedia
        showBadge: profileHover.hovered
        onClicked: root.imageClicked("banner")
    }

    RowLayout {
        id: details

        y: root.inlineProfile ? cover.height + Constants.sizeXs : avatarWrapper.y + avatarWrapper.height + Constants.sizeXs
        height: root.inlineProfile ? Math.max(implicitHeight, avatarWrapper.height) : implicitHeight
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.inlineProfile ? avatarWrapper.x + avatarWrapper.width + Constants.sizeSm : Constants.sizeLg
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
                text: Qt.formatDate(root.now, "dddd, d MMMM")
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                elide: Text.ElideRight
            }

        }

    }

    ProfileAvatar {
        id: avatarWrapper

        x: Constants.sizeLg
        y: root.inlineProfile ? details.y + (details.height - height) / 2 : cover.height - height / 2
        editing: root.editing
        mediaEnabled: root.mediaEnabled
        preloadMedia: root.preloadMedia
        onClicked: root.imageClicked("avatar")
    }

}
