import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Dashboard

DesktopWidgetFrame {
    id: root

    readonly property string style: appearance.style ?? "Detailed"
    readonly property bool detailed: style === "Detailed"
    readonly property bool labeled: style !== "Minimal"
    readonly property int weeks: appearance.weeks ?? 26
    readonly property var days: {
        const history = GithubService.contributionData;
        if (!weeks || !history.length)
            return history;

        // Keep the partial week on the right and start on a Sunday.
        const lastWeekday = new Date(history[history.length - 1].date).getUTCDay();
        return history.slice(-((weeks - 1) * 7 + lastWeekday + 1));
    }
    readonly property bool compact: calendar.columnCount <= 13
    readonly property int pitch: calendar.cellSize + calendar.cellSpacing
    readonly property int gutter: labeled ? 38 : 0
    readonly property var months: {
        const labels = [];
        for (let i = 0; i < days.length; i++) {
            if (days[i].date.slice(-2) !== "01")
                continue;

            const column = Math.floor((calendar.leadingDays + i) / 7);
            const month = Number(days[i].date.slice(5, 7)) - 1;
            labels.push({
                "column": column,
                "name": Qt.locale().monthName(month, Locale.ShortFormat)
            });
        }
        return labels;
    }
    readonly property var streaks: {
        let run = 0;
        let best = 0;
        const today = Qt.formatDate(new Date(), "yyyy-MM-dd");
        for (const day of days) {
            if (day.level > 0 || calendar.dayCount(day) > 0)
                run++;
            else if (day.date !== today)
                run = 0;
            best = Math.max(best, run);
        }
        return {
            "current": run,
            "best": best
        };
    }

    appearance: SettingsService.desktopGithubAppearance
    defaultPosition: preset(0.021448, 0.752224, 412, 236)
    position: SettingsService.desktopGithubPositions[output]
    followContentRatio: true
    naturalWidth: calendar.gridContentWidth + gutter + 2 * Constants.panelCardPadding
    naturalHeight: content.implicitHeight + 2 * Constants.panelCardPadding

    Column {
        id: content

        anchors.centerIn: parent
        width: root.gutter + calendar.gridContentWidth
        spacing: Constants.sizeSm
        scale: Math.min(root.width / root.naturalWidth, root.height / root.naturalHeight)
        opacity: GithubService.username.trim() ? 1 : 0
        enabled: false

        GridLayout {
            columns: root.compact ? 2 : 3
            visible: root.detailed
            width: parent.width
            columnSpacing: Constants.sizeXs

            SvgIcon {
                icon: "github"
                iconSize: Constants.sizeXl
                iconColor: Theme.fg
                flat: true
            }

            ThemedText {
                Layout.fillWidth: true
                text: GithubService.username
                customSize: Constants.sizeLg
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            ThemedText {
                Layout.columnSpan: root.compact ? 2 : 1
                visible: root.days.length > 0 && calendar.total >= 0
                text: calendar.total.toLocaleString(Qt.locale(), "f", 0) + (calendar.total === 1 ? " contribution" : " contributions")
                customSize: Constants.sizeMd
                font.weight: Font.DemiBold
            }

        }

        Item {
            width: parent.width
            height: calendar.height + (root.labeled ? Constants.sizeXl : 0)

            Repeater {
                model: root.labeled ? root.months : []

                ThemedText {
                    required property var modelData

                    x: calendar.x + modelData.column * root.pitch
                    width: Math.min(4 * root.pitch, parent.width - x)
                    visible: implicitWidth <= width
                    text: modelData.name
                    customSize: Constants.captionSize
                    color: Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
                }

            }

            Repeater {
                model: root.labeled ? [1, 3, 5] : []

                ThemedText {
                    required property int modelData

                    y: calendar.y + modelData * root.pitch + (calendar.cellSize - height) / 2
                    width: root.gutter - Constants.size2Xs
                    text: Qt.locale().dayName(modelData, Locale.ShortFormat)
                    elide: Text.ElideRight
                    customSize: Constants.captionSize
                    color: Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
                }

            }

            GithubContributionsWidget {
                id: calendar

                contributionData: root.days
                placeholderDays: (root.weeks || 52) * 7
                x: root.gutter
                anchors.bottom: parent.bottom
                width: gridContentWidth
                height: gridContentHeight
                leadingDays: root.labeled && root.days.length ? new Date(root.days[0].date).getUTCDay() : 0
            }

        }

        GridLayout {
            visible: root.labeled
            width: parent.width
            columns: 3
            columnSpacing: Constants.sizeXs
            rowSpacing: Constants.sizeXs

            Repeater {
                model: root.detailed && root.days.length ? [{
                    "label": root.compact ? "Current" : "Current streak",
                    "value": root.streaks.current + (root.streaks.current === 1 ? " day" : " days")
                }, {
                    "label": root.compact ? "Best" : "Best streak",
                    "value": root.streaks.best + (root.streaks.best === 1 ? " day" : " days")
                }, {
                    "label": root.compact ? "Avg/day" : "Daily average",
                    "value": calendar.total >= 0 ? (calendar.total / root.days.length).toLocaleString(Qt.locale(), "f", 1) : ""
                }] : []

                Column {
                    required property var modelData

                    visible: modelData.value !== ""
                    Layout.fillWidth: true
                    spacing: Constants.size3Xs

                    ThemedText {
                        text: parent.modelData.label
                        customSize: Constants.captionSize
                        color: Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
                    }

                    ThemedText {
                        text: parent.modelData.value
                        customSize: Constants.sizeMd
                        font.weight: Font.DemiBold
                    }

                }

            }

            RowLayout {
                Layout.columnSpan: 3
                Layout.alignment: Qt.AlignRight
                spacing: Constants.sizeXs

                ThemedText {
                    text: "Less"
                    customSize: Constants.captionSize
                }

                Row {
                    spacing: calendar.cellSpacing

                    Repeater {
                        model: 5

                        Rectangle {
                            required property int index

                            width: calendar.cellSize
                            height: width
                            radius: Constants.size3Xs
                            color: calendar.levelColor(index)
                        }

                    }

                }

                ThemedText {
                    text: "More"
                    customSize: Constants.captionSize
                }

            }

        }

    }

    ThemedText {
        anchors.centerIn: parent
        visible: !content.opacity
        text: "Set your GitHub username in Settings."
        scale: Math.min(1, root.width / root.naturalWidth)
    }

}
