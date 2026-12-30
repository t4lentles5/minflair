import QtQuick
import qs.Modules.Bar
import qs.Modules.Bar.Components

DrawerRegion {
    required property Item bar

    drawer: bar
    flare: BarStyleConfig.edgeBarRadius
    arcHeight: Math.round(bar.activeItem?.ry ?? 0)
}
