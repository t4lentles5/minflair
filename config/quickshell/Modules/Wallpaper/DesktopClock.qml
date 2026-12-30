import QtQuick
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar

Rectangle {
    id: root

    required property string output
    property var position: SettingsService.desktopClockPositions[output]
    property var appearance: SettingsService.desktopClockAppearance
    readonly property bool showSeconds: appearance.showSeconds ?? false
    readonly property bool showPeriod: appearance.showPeriod ?? true
    readonly property bool showWeekday: appearance.showWeekday ?? true
    readonly property bool showDate: appearance.showDate ?? true
    readonly property bool showYear: appearance.showYear ?? false
    readonly property bool hasDate: showWeekday || showDate || showYear
    readonly property bool dateAbove: appearance.dateAbove ?? false
    readonly property string alignment: appearance.alignment ?? "Center"
    readonly property string family: appearance.family || Constants.fontFamily
    readonly property real textScale: appearance.fontScale ?? 1
    readonly property real scaledFont: SettingsService.fontScale * textScale
    readonly property int rounding: appearance.radius ?? Constants.size2Xl
    readonly property int margin: 8
    readonly property int topInset: margin + BarStyleConfig.barHeight(SettingsService.barStyle)
        + BarStyleConfig.barMarginTop(SettingsService.barStyle)
    readonly property int availableWidth: Math.max(1, parent.width - 2 * margin)
    readonly property int availableHeight: Math.max(1, parent.height - topInset - margin)
    readonly property int travelX: Math.max(0, parent.width - width - 2 * margin)
    readonly property int travelY: Math.max(0, parent.height - height - topInset - margin)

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
    x: coordinate(margin + (position?.x ?? 0.05) * travelX, columns, position?.free)
    y: coordinate(topInset + (position?.y ?? 0.1) * travelY, rows, position?.free)
    // Keep the chosen frame stable as the time and date change. Older positions
    // use the original content size until a corner is dragged.
    readonly property int naturalWidth: Math.ceil(content.implicitWidth) + 2 * Constants.sizeXl
    readonly property int naturalHeight: Math.ceil(content.implicitHeight) + 2 * Constants.panelCardPadding
    readonly property int frameWidth: position?.size?.width ?? naturalWidth
    readonly property int frameHeight: position?.size?.height ?? naturalHeight
    readonly property real fit: Math.min(1, availableWidth / frameWidth, availableHeight / frameHeight)
    width: Math.round(frameWidth * fit)
    height: Math.round(frameHeight * fit)
    radius: Math.min(rounding, width / 2, height / 2)
    readonly property bool showBackground: appearance.showBackground ?? true
    readonly property bool swapColors: appearance.swapColors ?? false
    readonly property color foreground: swapColors ? Theme.opaqueBg : Theme.fg
    readonly property color backgroundColor: !showBackground ? Qt.alpha(Theme.bg, 0)
        : swapColors ? Qt.alpha(Theme.fg, Theme.bg.a) : Theme.bg
    readonly property var digits: SystemInfoService.clockTime.split(":")
    readonly property var schemes: ({
        "Mono": { time: "fg", date: "fg" },
        "Accent": { time: "accent", date: "fg" },
        "Duo": { time: "accent", date: "accentComplementary" },
        "Calendar": { time: "fg", date: "accent" }
    })
    readonly property bool hasCustomColors: Object.keys(appearance.textColors ?? {}).length > 0
    readonly property string scheme: appearance.scheme ?? (hasCustomColors ? "Custom" : "Mono")

    // Store palette roles so a wallpaper or theme change updates every scheme.
    function partColor(part, name = scheme) {
        const group = ["weekday", "date", "year"].includes(part) ? "date" : "time";
        const role = name === "Custom" ? appearance.textColors?.[part] : schemes[name]?.[group];
        switch (role) {
        case "bg": return swapColors ? Theme.fg : Theme.opaqueBg;
        case "accent": return Theme.accent;
        case "accentComplementary": return Theme.accentComplementary;
        default: return foreground;
        }
    }

    color: Qt.alpha(Theme.bg, 0)

    ShadowedBackground {
        anchors.fill: parent
        z: -1
        backgroundColor: root.backgroundColor
        radius: root.radius
    }

    Item {
        id: content

        readonly property int gap: root.hasDate ? Constants.size2Xs : 0
        implicitWidth: Math.max(timeRow.implicitWidth, dateRow.implicitWidth)
        implicitHeight: timeRow.implicitHeight + dateRow.implicitHeight + gap
        anchors.centerIn: parent
        scale: Math.min(root.width / root.naturalWidth, root.height / root.naturalHeight)

        function alignedX(rowWidth) {
            const space = width - rowWidth;
            return root.alignment === "Left" ? 0 : root.alignment === "Right" ? space : Math.round(space / 2);
        }

        Row {
            id: timeRow

            x: content.alignedX(width)
            y: root.dateAbove ? dateRow.implicitHeight + content.gap : 0

            ThemedText {
                id: hours

                text: root.digits[0]
                font.family: root.family
                fontScale: root.scaledFont
                customSize: Constants.size4Xl
                font.weight: Font.DemiBold
                color: root.partColor("hours")
            }

            ThemedText {
                text: ":" + root.digits[1]
                font: hours.font
                color: root.partColor("minutes")
            }

            ThemedText {
                visible: root.showSeconds
                text: visible ? ":" + Qt.formatTime(SystemInfoService.currentTime, "ss") : ""
                font: hours.font
                color: root.partColor("seconds")
            }

            ThemedText {
                visible: root.showPeriod && !SettingsService.clock24h
                anchors.baseline: hours.baseline
                text: " " + SystemInfoService.clockPeriod
                font.family: root.family
                fontScale: root.scaledFont
                font.weight: Font.Bold
                color: root.partColor("period")
            }
        }

        Row {
            id: dateRow

            x: content.alignedX(width)
            y: root.dateAbove ? 0 : timeRow.implicitHeight + content.gap
            spacing: Math.round(Constants.size2Xs * root.scaledFont)

            Repeater {
                model: ["weekday", "date", "year"]

                ThemedText {
                    required property string modelData

                    visible: modelData === "weekday" ? root.showWeekday : modelData === "date" ? root.showDate : root.showYear
                    font.family: root.family
                    fontScale: root.scaledFont
                    font.weight: Font.Medium
                    color: root.partColor(modelData)
                    text: {
                        if (modelData === "weekday")
                            return Qt.formatDate(SystemInfoService.today, "dddd") + (root.showDate || root.showYear ? "," : "");
                        return Qt.formatDate(SystemInfoService.today, modelData === "date" ? "d MMMM" : "yyyy");
                    }
                }
            }
        }
    }
}
