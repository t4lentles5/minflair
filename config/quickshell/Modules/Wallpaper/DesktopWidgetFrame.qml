import QtQuick
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar

Rectangle {
    id: root

    required property string output
    property var position
    required property var defaultPosition
    readonly property var placement: position ?? defaultPosition
    property int naturalWidth
    property int naturalHeight
    property var appearance: ({})
    readonly property bool showBackground: appearance.showBackground ?? true
    readonly property int rounding: appearance.radius ?? Constants.size2Xl
    property color backgroundColor: showBackground ? Theme.bg : Qt.alpha(Theme.bg, 0)
    readonly property int margin: 8
    readonly property int topInset: margin + BarStyleConfig.barHeight(SettingsService.barStyle)
        + BarStyleConfig.barMarginTop(SettingsService.barStyle)
    readonly property int availableWidth: Math.max(1, parent.width - 2 * margin)
    readonly property int availableHeight: Math.max(1, parent.height - topInset - margin)
    readonly property int travelX: Math.max(0, parent.width - width - 2 * margin)
    readonly property int travelY: Math.max(0, parent.height - height - topInset - margin)

    // Preserve the two columns on smaller displays without scaling saved sizes.
    function preset(x, y, width, height, free = false) {
        const scale = Math.min(1, availableWidth / 1904, availableHeight / 1024);
        return { x, y, free, size: { width: Math.max(1, Math.round(width * scale)),
                                    height: Math.max(1, Math.round(height * scale)) } };
    }

    // Keep the exact far margin as a final stop even for a partial grid cell.
    function gridStops(start, travel, step) {
        const stops = [start];
        for (let offset = step; step > 0 && offset <= travel - step / 2; offset += step)
            stops.push(start + offset);
        if (travel > 0)
            stops.push(start + travel);
        return stops;
    }

    function coordinate(value, stops, free) {
        const pixel = Math.round(Math.max(stops[0], Math.min(stops[stops.length - 1], value)));
        if (free)
            return pixel;
        let index = 0;
        while (index + 1 < stops.length && pixel >= (stops[index] + stops[index + 1]) / 2)
            index++;
        return stops[index];
    }

    readonly property var columns: gridStops(margin, travelX, margin)
    readonly property var rows: gridStops(topInset, travelY, margin)
    x: coordinate(margin + (placement.x ?? defaultPosition.x) * travelX, columns, placement.free)
    y: coordinate(topInset + (placement.y ?? defaultPosition.y) * travelY, rows, placement.free)
    readonly property int frameWidth: placement.size?.width ?? naturalWidth
    property bool followContentRatio: false
    readonly property int frameHeight: followContentRatio && naturalWidth > 0
        ? Math.round(frameWidth * naturalHeight / naturalWidth)
        : placement.size?.height ?? naturalHeight
    readonly property real fit: Math.min(1, availableWidth / frameWidth, availableHeight / frameHeight)
    width: Math.round(frameWidth * fit)
    height: Math.round(frameHeight * fit)
    radius: Math.min(rounding, width / 2, height / 2)
    color: Qt.alpha(Theme.bg, 0)

    ShadowedBackground {
        anchors.fill: parent
        z: -1
        backgroundColor: root.backgroundColor
        radius: root.radius
    }

}
