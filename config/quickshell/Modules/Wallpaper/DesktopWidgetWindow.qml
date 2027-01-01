import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Core.Components
import qs.Core.Services

PanelWindow {
    id: root

    required property DesktopClock clockItem
    required property DesktopMusic musicItem
    required property DesktopSystem systemItem
    required property DesktopGithub githubItem
    required property DesktopFetch fetchItem
    required property DesktopWeather weatherItem
    required property DesktopTasks tasksItem
    property Rectangle widgetPicker: null
    property Region widgetBlur
    property bool blurEnabled: true

    WlrLayershell.namespace: "quickshell"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    color: Qt.alpha(Theme.bg, 0)
    BackgroundEffect.blurRegion: root.blurEnabled && (CompositorService.isNiri || HyprlandService.shellBlurActive) ? root.widgetBlur : null

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    widgetBlur: Region {
        SurfaceBlurRegion {
            surfaceItem: root.clockItem
            backgroundColor: root.clockItem?.backgroundColor ?? Theme.bg
            cornerRadius: root.clockItem?.radius ?? 0
        }

        SurfaceBlurRegion {
            surfaceItem: root.musicItem
            backgroundColor: root.musicItem?.backgroundColor ?? Theme.bg
            cornerRadius: root.musicItem?.radius ?? 0
        }

        SurfaceBlurRegion {
            surfaceItem: root.systemItem
            backgroundColor: root.systemItem?.backgroundColor ?? Theme.bg
            cornerRadius: root.systemItem?.radius ?? 0
        }

        SurfaceBlurRegion {
            surfaceItem: root.githubItem
            backgroundColor: root.githubItem?.backgroundColor ?? Theme.bg
            cornerRadius: root.githubItem?.radius ?? 0
        }

        SurfaceBlurRegion {
            surfaceItem: root.fetchItem
            backgroundColor: root.fetchItem?.backgroundColor ?? Theme.bg
            cornerRadius: root.fetchItem?.radius ?? 0
        }

        SurfaceBlurRegion {
            surfaceItem: root.weatherItem
            backgroundColor: root.weatherItem?.backgroundColor ?? Theme.bg
            cornerRadius: root.weatherItem?.radius ?? 0
        }

        SurfaceBlurRegion {
            surfaceItem: root.tasksItem
            backgroundColor: root.tasksItem?.backgroundColor ?? Theme.bg
            cornerRadius: root.tasksItem?.radius ?? 0
        }

        SurfaceBlurRegion {
            surfaceItem: root.widgetPicker
            cornerRadius: root.widgetPicker?.radius ?? 0
        }
    }
}
