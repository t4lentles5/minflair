import QtQuick
import qs.Core
import qs.Core.Components
import qs.Core.Services

DesktopWidgetFrame {
    id: root

    defaultPosition: preset(0.98255, 0.078721, 414, 211)
    position: SettingsService.desktopClockPositions[output]
    appearance: SettingsService.desktopClockAppearance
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
    // Keep the chosen frame stable as the time and date change. Older positions
    // use the original content size until a corner is dragged.
    naturalWidth: Math.ceil(content.implicitWidth) + 2 * Constants.sizeXl
    naturalHeight: Math.ceil(content.implicitHeight) + 2 * Constants.panelCardPadding
    readonly property bool swapColors: appearance.swapColors ?? false
    readonly property color foreground: swapColors ? Theme.opaqueBg : Theme.fg
    backgroundColor: !showBackground ? Qt.alpha(Theme.bg, 0)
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
