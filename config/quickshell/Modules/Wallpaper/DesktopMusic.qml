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

    defaultPosition: preset(0.985195, 0.812352, 418, 182, true)
    position: SettingsService.desktopMusicPositions[output]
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
