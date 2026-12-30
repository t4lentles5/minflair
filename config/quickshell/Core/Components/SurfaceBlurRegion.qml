import QtQuick
import Quickshell
import qs.Core

Region {
    id: root

    property Item surfaceItem: null
    property color backgroundColor: Theme.bg
    property real cornerRadius: 0

    // Only gate the fade, so translucent themes keep their blur.
    item: surfaceItem && surfaceItem.visible && backgroundColor.a > 0 && surfaceItem.opacity >= PanelMetrics.blurFadeThreshold ? surfaceItem : null
    radius: Math.round(cornerRadius)
}
