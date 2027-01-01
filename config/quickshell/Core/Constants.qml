import QtQuick
import qs.Core.Services
pragma Singleton

QtObject {
    // Keep in sync with the release changelog.
    readonly property string appVersion: "2.6.1"
    property string fontFamily: SettingsService.fontFamily
    property int size3Xs: 2
    property int size2Xs: 4
    property int sizeXs: 8
    property int sizeSm: 12
    property int sizeMd: 14
    property int sizeLg: 16
    property int sizeXl: 20
    property int size2Xl: 24
    property int size3Xl: 32
    property int size4Xl: 40
    property int size5Xl: 48
    readonly property int cropEditorWidth: size5Xl * 12
    // Shared control geometry and interaction states.
    readonly property int hairline: 1
    readonly property int captionSize: 11
    readonly property real sectionLetterSpacing: 0.8
    readonly property real secondaryTextOpacity: 0.68
    readonly property real secondaryIconOpacity: 0.78
    readonly property real controlPressedScale: 0.95
    readonly property real controlHoverScale: 1.05
    // Shared panel geometry
    readonly property int panelCardRadius: sizeLg
    readonly property int panelCardPadding: sizeSm
    readonly property int panelCardSpacing: sizeLg
    readonly property int appNavRowHeight: Math.max(size4Xl, Math.ceil(paddedIconSize * SettingsService.fontScale) + sizeLg)
    // Extra room for glyphs with wider margins in their SVG viewBox.
    readonly property int paddedIconSize: sizeLg + size3Xs
    readonly property int barIndicatorHeight: size2Xl + size2Xs
    // Gaming bar surface height. The surface, its exclusive zone and the overlay
    // must always use the same value, so it lives here as a single source of truth.
    property int gamingBarHeight: size3Xl + 2
    // Island idle pill height. The pills, the exclusive zone (bar surface) and
    // the overlay's starting height must share this value or gaps appear.
    property int islandBarHeight: size3Xl + size2Xs
    readonly property real durationFactor: (CompositorService.shellAnimationsEnabled && !DisplayProfileService.gameModeActive && SystemInfoService.powerProfile !== "power-saver") ? (1 / Math.max(0.1, CompositorService.shellAnimationSpeed)) : 0
    property int animUltraFast: Math.round(100 * durationFactor)
    property int animFast: Math.round(150 * durationFactor)
    property int animNormal: Math.round(250 * durationFactor)
    property int animSlow: Math.round(350 * durationFactor)
    property int animExpressive: Math.round(500 * durationFactor)
}
