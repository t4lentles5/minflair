import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Core.Components
import qs.Core.Services

PanelWindow {
    id: root

    required property DesktopClock clockItem
    property Region clockBlur

    WlrLayershell.namespace: "quickshell"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    color: Qt.alpha(Theme.bg, 0)
    BackgroundEffect.blurRegion: CompositorService.isNiri || HyprlandService.shellBlurActive ? root.clockBlur : null

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    clockBlur: SurfaceBlurRegion {
        surfaceItem: root.clockItem
        backgroundColor: root.clockItem.backgroundColor
        cornerRadius: root.clockItem.radius
    }

}
