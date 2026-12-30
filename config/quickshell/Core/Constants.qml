import QtQuick
import qs.Core.Services
pragma Singleton

QtObject {
    // Single source of truth for the version shown in the UI (sidebar footer,
    // Settings → System Info). Keep it in sync with the release changelog.
    readonly property string appVersion: "2.6.0"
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
    readonly property int lockClockSize: size5Xl * 2 + sizeLg
    readonly property int lockInputWidth: size5Xl * 6
    readonly property int lockEntryDuration: Math.round(700 * durationFactor)
    readonly property int lockFrameTimeout: 100
    readonly property int lockIdleDelay: 12000
    readonly property int lockConfirmDelay: 4000
    readonly property real lockSurfaceOpacity: 0.68
    readonly property real lockEdgeOpacity: 0.48
    readonly property real lockCenterOpacity: 0.66
    readonly property int profileAvatarSize: size5Xl + sizeLg
    readonly property int dashboardColumnWidth: 440
    readonly property int profileBannerHeight: size5Xl * 2 + sizeXs
    readonly property int profileCardWidth: 378
    readonly property int cropEditorWidth: size5Xl * 12
    readonly property int cropStageHeight: size5Xl * 6
    readonly property real profileBannerHoverScale: 1.03
    // Shared control geometry and interaction states.
    readonly property int connectionListMinHeight: size4Xl * 2
    readonly property int hairline: 1
    readonly property real captureDimOpacity: 0.28
    readonly property real captureGuideOpacity: 0.5
    readonly property int captionSize: 11
    readonly property real sectionLetterSpacing: 0.8
    readonly property real blurFadeThreshold: 0.45
    readonly property real secondaryTextOpacity: 0.68
    readonly property real secondaryIconOpacity: 0.78
    readonly property real buttonContentHoverScale: 1.025
    readonly property real cardPressedScale: 0.985
    readonly property real controlPressedScale: 0.95
    readonly property real wallpaperParallaxFactor: 0.3
    readonly property real wallpaperCardsExitScale: 0.68
    readonly property real wallpaperCardsBackdropScale: 1.4
    readonly property real wallpaperCardsDim: 0.24
    readonly property real wallpaperZoomOutScale: 0.85
    readonly property real wallpaperSpringOvershoot: 1.1
    readonly property real controlHoverScale: 1.05
    readonly property int sliderValueWidth: 38
    readonly property real sliderHandleHoverScale: 1.08
    readonly property real sliderHandlePressedScale: 1.15
    readonly property int sliderWheelSteps: 20
    // Shared panel geometry
    readonly property int panelCardRadius: sizeLg
    readonly property int panelCardPadding: sizeSm
    readonly property int panelCardSpacing: sizeLg
    readonly property int notificationCenterHeight: 450
    readonly property int packageSpecsWidth: 320
    readonly property int appSidebarWidth: 240
    readonly property int appNavIconSize: 18
    readonly property int appNavRowHeight: Math.max(size4Xl, Math.ceil(appNavIconSize * SettingsService.fontScale) + sizeLg)
    // Control Center
    readonly property int barCenterReserve: size5Xl * 3
    readonly property int barMetersMinWidth: 1152
    readonly property int barAppMinWidth: 960
    readonly property int barAppMaxWidth: size5Xl * 2
    // Extra room for glyphs with wider margins in their SVG viewBox.
    readonly property int barPaddedIconSize: sizeLg + size3Xs
    readonly property int barIndicatorHeight: size2Xl + size2Xs
    readonly property int barTrayWidth: size5Xl * 3
    readonly property int barMediaWidth: sizeXl + sizeXs + sizeMd
    // Match decode sizes so the bar keeps the widget cover in the Qt image cache.
    readonly property size musicCoverSourceSize: Qt.size(256, 256)
    readonly property real edgeBarWidthRatio: 0.85
    readonly property int edgeBarRadius: size4Xl / 2
    readonly property int edgeTrayMaxWidth: 340
    readonly property int edgeTrayMinHeight: 120
    readonly property int edgeTrayMaxHeight: 380
    readonly property int controlCenterWidth: 500
    readonly property int quickTileWidth: 200
    readonly property int powerProfileWidth: 140
    readonly property int deviceRowHeight: size5Xl + sizeSm
    readonly property int deviceActionHeight: size3Xl - size3Xs
    readonly property int deviceProgressHeight: 3
    readonly property int controlCenterResetDelay: Math.round(300 * durationFactor)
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
    property int animUltraSlow: Math.round(400 * durationFactor)
    property int animExpressive: Math.round(500 * durationFactor)
}
