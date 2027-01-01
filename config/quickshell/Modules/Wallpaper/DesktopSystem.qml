import QtQuick
import qs.Core
import qs.Core.Services
import qs.Modules.Dashboard

DesktopWidgetFrame {
    id: root

    readonly property bool bars: appearance.bars ?? false
    readonly property bool showGpu: appearance.showGpu ?? true
    readonly property bool showDisk: appearance.showDisk ?? true
    readonly property bool showDetails: appearance.showDetails ?? bars
    readonly property bool showTicks: appearance.showTicks ?? true

    appearance: SettingsService.desktopSystemAppearance
    defaultPosition: preset(0.02139, 0.31753, 408, 116)
    position: SettingsService.desktopSystemPositions[output]
    followContentRatio: true
    naturalWidth: Math.max(1, content.implicitWidth)
    naturalHeight: Math.max(1, content.implicitHeight)

    Loader {
        id: content

        active: root.visible
        anchors.centerIn: parent
        scale: Math.min(root.width / root.naturalWidth, root.height / root.naturalHeight)

        sourceComponent: SystemUsageSummary {
            Component.onCompleted: SystemStats.desktopConsumers++
            Component.onDestruction: SystemStats.desktopConsumers--
            bars: root.bars
            interactive: false
            backgroundColor: Qt.alpha(Theme.bg, 0)
            useBorder: false
            showGpu: root.showGpu
            showDisk: root.showDisk
            showDetails: root.showDetails
            showTicks: root.showTicks
        }

    }

}
