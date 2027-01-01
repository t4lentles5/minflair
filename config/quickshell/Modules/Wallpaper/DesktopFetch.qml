import "Components"
import QtQuick
import Quickshell.Io
import qs.Core
import qs.Core.Services

DesktopWidgetFrame {
    id: root

    readonly property string style: appearance.style ?? "Classic"
    readonly property bool showPalette: appearance.showPalette ?? true
    readonly property string uptimeText: uptime.formatted

    appearance: SettingsService.desktopFetchAppearance
    position: SettingsService.desktopFetchPositions[output]
    defaultY: 0.35
    followContentRatio: true
    naturalWidth: content.width + 2 * Constants.panelCardPadding
    naturalHeight: content.implicitHeight + 2 * Constants.panelCardPadding

    FileView {
        id: uptime

        property string formatted: "—"

        path: "/proc/uptime"
        preload: true
        onLoaded: {
            const minutes = Math.floor(parseFloat(text()) / 60);
            formatted = Number.isFinite(minutes) ? Math.floor(minutes / 60) + "h " + minutes % 60 + "m" : "—";
        }
    }

    Connections {
        function onCurrentMinuteChanged() {
            uptime.reload();
        }

        target: SystemInfoService
    }

    FetchContent {
        id: content

        anchors.centerIn: parent
        style: root.style
        showPalette: root.showPalette
        uptimeText: root.uptimeText
        scale: Math.min(root.width / root.naturalWidth, root.height / root.naturalHeight)
    }

}
