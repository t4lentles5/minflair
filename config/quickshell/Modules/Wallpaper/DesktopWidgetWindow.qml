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
    required property DesktopTasks tasksItem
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
            backgroundColor: root.clockItem.backgroundColor
            cornerRadius: root.clockItem.radius
        }

        SurfaceBlurRegion {
            surfaceItem: root.musicItem
            backgroundColor: root.musicItem.backgroundColor
            cornerRadius: root.musicItem.radius
        }

        SurfaceBlurRegion {
            surfaceItem: root.systemItem
            backgroundColor: root.systemItem.backgroundColor
            cornerRadius: root.systemItem.radius
        }

        SurfaceBlurRegion {
            surfaceItem: root.githubItem
            backgroundColor: root.githubItem.backgroundColor
            cornerRadius: root.githubItem.radius
        }

        SurfaceBlurRegion {
            surfaceItem: root.tasksItem
            backgroundColor: root.tasksItem.backgroundColor
            cornerRadius: root.tasksItem.radius
        }

    }

}
