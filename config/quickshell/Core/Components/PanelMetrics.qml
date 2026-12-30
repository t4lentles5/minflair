import QtQuick
import qs.Core
pragma Singleton

QtObject {
    readonly property int profileAvatarSize: Constants.size5Xl + Constants.sizeLg
    readonly property int dashboardColumnWidth: 440
    readonly property int profileBannerHeight: Constants.size5Xl * 2 + Constants.sizeXs
    readonly property int profileCardWidth: 378
    readonly property real blurFadeThreshold: 0.45
    readonly property int notificationCenterHeight: 450
    readonly property int appSidebarWidth: 240
    readonly property int controlCenterWidth: 500
    readonly property int quickTileWidth: 200
}
