import QtQuick
import qs.Core
import qs.Core.Services
import qs.Modules.Music

DesktopWidgetFrame {
    id: root

    appearance: SettingsService.desktopMusicAppearance
    readonly property bool compact: appearance.compact ?? false

    readonly property bool showArtist: appearance.showArtist ?? true
    readonly property bool showProgress: appearance.showProgress ?? true

    readonly property bool pickerOpen: player.item?.pickerOpen ?? false

    function closePicker() {
        player.item?.closePicker();
    }

    position: SettingsService.desktopMusicPositions[output]
    defaultY: 0.55
    naturalWidth: player.implicitWidth + 2 * Constants.panelCardPadding
    naturalHeight: player.implicitHeight + 2 * Constants.panelCardPadding

    Loader {
        id: player

        anchors.centerIn: parent
        active: root.visible
        scale: Math.min(root.width / root.naturalWidth, root.height / root.naturalHeight)

        sourceComponent: MiniMusicWidget {
            displayScale: player.scale
            showArtist: root.showArtist
            showProgress: root.showProgress
            showCover: !root.compact
            playerWidth: root.compact ? 280 : 410
        }
    }
}
