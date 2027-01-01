import "Components"
import QtQuick
import qs.Core
import qs.Core.Services

DesktopWidgetFrame {
    id: root

    readonly property string style: appearance.style ?? "Classic"
    readonly property bool showPalette: appearance.showPalette ?? true
    readonly property bool showAvatar: appearance.showAvatar ?? true
    readonly property bool showName: appearance.showName ?? true

    function bannerFor(layout) {
        return appearance[layout]?.banner ?? (layout === "Detailed");
    }

    appearance: SettingsService.desktopFetchAppearance
    position: SettingsService.desktopFetchPositions[output]
    defaultY: 0.35
    followContentRatio: true
    naturalWidth: content.width + 2 * Constants.panelCardPadding
    naturalHeight: content.implicitHeight + 2 * Constants.panelCardPadding

    FetchContent {
        id: content

        anchors.centerIn: parent
        style: root.style
        widget: root
        scale: Math.min(root.width / root.naturalWidth, root.height / root.naturalHeight)
    }

}
