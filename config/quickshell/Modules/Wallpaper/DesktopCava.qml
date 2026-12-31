import QtQuick
import Quickshell
import qs.Core
import qs.Core.Services
import qs.Modules.Bar

Item {
    id: root

    required property string output
    property var appearance: SettingsService.desktopCavaAppearance
    property bool preview: false
    readonly property bool hasBar: SettingsService.barShowSecondary || output === Quickshell.screens[0]?.name
    readonly property int bezel: hasBar && SettingsService.barConvexMode ? Constants.sizeXs : 0
    readonly property int topInset: hasBar ? BarStyleConfig.barHeight(SettingsService.barStyle)
        + BarStyleConfig.barMarginTop(SettingsService.barStyle) : 0
    readonly property int maxHeight: Math.max(20, Math.min(600, appearance.maxHeight ?? 150))
    readonly property int gap: Math.max(0, Math.min(24, appearance.gap ?? 4))
    readonly property bool solid: appearance.solid ?? false
    readonly property var palette: ({
        accent: Theme.accent,
        accentComplementary: Theme.accentComplementary,
        fg: Theme.fg,
        opaqueBg: Theme.opaqueBg
    })
    readonly property string startRole: palette[appearance.startRole] !== undefined ? appearance.startRole : "accent"
    readonly property string endRole: palette[appearance.endRole] !== undefined ? appearance.endRole : "accentComplementary"
    readonly property color startColor: Qt.alpha(palette[startRole] ?? Theme.accent, 1)
    readonly property color endColor: Qt.alpha(palette[endRole] ?? Theme.accentComplementary, 1)
    readonly property bool live: CavaService.isCavaActive && CavaService.cavaData.length > 0
    // Keep the 36 audio bands independent of the display density.
    readonly property int bands: 36
    readonly property int barCount: Math.max(bands, Math.min(288, Math.round((width + gap) / (10 + gap))))
    readonly property real spacing: Math.min(gap, width / barCount * 0.75)
    readonly property real pitch: (width + spacing) / barCount

    x: bezel
    width: Math.max(0, parent.width - 2 * bezel)
    height: Math.max(0, Math.min(maxHeight, parent.height - topInset - bezel))
    y: parent.height - bezel - height

    CavaConsumer {
        active: root.visible && MprisService.isPlaying
    }

    // Animate each source once, then interpolate the bars between adjacent bands.
    Repeater {
        id: spectrum

        model: root.visible && (root.live || root.preview) ? root.bands : 0

        Item {
            required property int index

            readonly property real sample: root.live
                ? Math.max(0, Math.min(100, CavaService.cavaData[index] ?? 0)) / 100
                : 0.46 + 0.23 * Math.sin(index * 0.6) + 0.17 * Math.sin(index * 2.3)
            readonly property real level: Math.sqrt(sample) * 0.4 + sample * 0.6
        }
    }

    Repeater {
        model: spectrum.count > 0 ? root.barCount : 0

        Rectangle {
            required property int index

            readonly property real band: index * (root.bands - 1) / (root.barCount - 1)
            readonly property int leftBand: Math.floor(band)
            readonly property real fraction: band - leftBand
            readonly property real blend: fraction * fraction * (3 - 2 * fraction)
            readonly property Item first: spectrum.itemAt(leftBand)
            readonly property Item second: spectrum.itemAt(Math.min(leftBand + 1, root.bands - 1))
            readonly property real tipRadius: Math.min(width / 2, height / 2)

            x: Math.round(index * root.pitch)
            width: Math.round((index + 1) * root.pitch - root.spacing) - x
            height: root.height * ((first?.level ?? 0) * (1 - blend) + (second?.level ?? 0) * blend)
            y: root.height - height
            topLeftRadius: tipRadius
            topRightRadius: topLeftRadius
            color: root.solid ? root.startColor
                : Qt.tint(root.startColor, Qt.alpha(root.endColor, index / (root.barCount - 1)))
        }
    }
}
