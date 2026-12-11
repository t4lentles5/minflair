import QtQuick
import Quickshell
import qs.Core

Region {
    id: root

    property Item surfaceItem: null
    property color backgroundColor: Theme.bg
    property real cornerRadius: 0

    // Like Hyprland's ignore_alpha, ignore transparent decorations and fades.
    item: surfaceItem && surfaceItem.visible && surfaceItem.opacity * backgroundColor.a >= 0.45
        ? surfaceItem : null
    radius: Math.round(cornerRadius)
}
