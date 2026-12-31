import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    property real rasterScale: 1

    required property bool configured
    required property bool onScreen
    readonly property bool popupVisible: menu.visible

    function close() {
        menu.close();
    }

    readonly property bool highlighted: hover.hovered || menu.visible

    implicitHeight: heading.implicitHeight
    onOnScreenChanged: {
        if (!onScreen)
            menu.close();
    }

    RowLayout {
        id: heading

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(parent.width, implicitWidth)
        spacing: Constants.size2Xs

        SvgIcon {
            icon: "music"
            flat: true
            rasterScale: root.rasterScale
            iconSize: Constants.sizeMd
            iconColor: Theme.accent
        }

        ThemedText {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: root.configured ? MprisService.activePlayerName || MprisService.getDisplayName(SettingsService.musicPlayer) : "Choose Player"
            customSize: Constants.captionSize
            color: !root.configured || root.highlighted ? Theme.accent : Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
            elide: Text.ElideRight
        }

        SvgIcon {
            flat: true
            rasterScale: root.rasterScale
            iconSize: Constants.sizeSm
            icon: menu.visible ? "chevron-up" : "chevron-down"
            iconColor: root.highlighted ? Theme.accent : Theme.muted
        }
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: menu.visible ? menu.close() : menu.open()
    }

    Popup {
        id: menu

        // The trigger handles its own click so release cannot reopen the popup.
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        y: root.height + Constants.size2Xs
        width: root.width
        padding: Constants.size2Xs
        margins: Constants.sizeXs
        focus: true
        onAboutToShow: {
            players.currentIndex = Math.max(0, players.model.indexOf(SettingsService.musicPlayer));
        }
        onOpened: players.positionViewAtIndex(players.currentIndex, ListView.Contain)
        background: Rectangle {
            radius: Constants.sizeSm
            color: Theme.opaqueBg
            border.color: Theme.border
        }

        contentItem: ListView {
            id: players

            implicitHeight: Math.min(count, 4) * Constants.size3Xl
            model: MprisService.playerOptions.filter(player => player !== "custom")
            clip: true
            focus: true
            Keys.onReturnPressed: currentItem?.click()
            ScrollIndicator.vertical: ScrollIndicator {}

            delegate: ItemDelegate {
                id: option

                required property string modelData
                readonly property bool selected: modelData === (SettingsService.musicPlayer || "none")

                width: ListView.view.width
                height: Constants.size3Xl
                onClicked: {
                    MprisService.setDefaultPlayer(modelData);
                    menu.close();
                }
                background: Rectangle {
                    radius: Constants.sizeXs
                    color: option.hovered || option.ListView.isCurrentItem ? Theme.bgSecondary : Qt.alpha(Theme.bg, 0)
                }
                contentItem: RowLayout {
                    ThemedText {
                        Layout.fillWidth: true
                        text: MprisService.getDisplayName(option.modelData)
                        color: option.selected ? Theme.accent : Theme.fg
                        elide: Text.ElideRight
                    }

                    SvgIcon {
                        visible: option.selected
                        icon: "check"
                        flat: true
                        rasterScale: root.rasterScale
                        iconSize: Constants.sizeMd
                        iconColor: Theme.accent
                    }
                }
            }
        }
    }
}
