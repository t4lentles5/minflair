import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    property var contributionData: GithubService.contributionData
    readonly property int cellCount: root.contributionData.length > 0 ? root.contributionData.length : 364
    readonly property int columnCount: Math.max(1, Math.ceil(cellCount / 7))
    readonly property real cellSize: 11
    readonly property real cellSpacing: 3
    readonly property real gridContentWidth: columnCount * cellSize + Math.max(0, columnCount - 1) * cellSpacing
    readonly property real gridContentHeight: 7 * cellSize + 6 * cellSpacing
    property Item hoveredCell: null
    readonly property int total: {
        let sum = 0;
        for (const day of contributionData) {
            const count = dayCount(day);
            if (count < 0)
                return -1;

            sum += count;
        }
        return sum;
    }

    function dayCount(day) {
        if (typeof day.count === "number")
            return day.count;

        const match = (day.tooltip || "").match(/^(No|[\d,]+) contributions?\b/i);
        if (!match)
            return day.level === 0 ? 0 : -1;

        return Number(match[1].replace(/,/g, "")) || 0;
    }

    function scrollToLatest() {
        if (flickable && flickable.contentWidth > flickable.width)
            flickable.contentX = flickable.contentWidth - flickable.width;

    }

    clip: true
    implicitHeight: gridContentHeight
    onContributionDataChanged: Qt.callLater(scrollToLatest)

    ThemedTooltip {
        parent: root.hoveredCell || root
        visible: root.hoveredCell !== null
        text: root.hoveredCell ? root.hoveredCell.description : ""
    }

    Flickable {
        id: flickable

        anchors.fill: parent
        contentWidth: grid.implicitWidth
        contentHeight: root.gridContentHeight
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick
        clip: true
        interactive: true
        onWidthChanged: root.scrollToLatest()

        WheelHandler {
            onWheel: (event) => {
                let delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                flickable.contentX = Math.max(0, Math.min(flickable.contentWidth - flickable.width, flickable.contentX - delta));
            }
        }

        GridLayout {
            id: grid

            rows: 7
            flow: GridLayout.TopToBottom
            columnSpacing: root.cellSpacing
            rowSpacing: root.cellSpacing
            implicitWidth: root.gridContentWidth
            implicitHeight: root.gridContentHeight

            Repeater {
                model: root.contributionData.length > 0 ? root.contributionData : 364

                Rectangle {
                    id: cell

                    readonly property string description: {
                        if (typeof modelData === "number")
                            return "";

                        const count = root.dayCount(modelData);
                        if (count < 0)
                            return modelData.tooltip || modelData.date;

                        return modelData.date + " · " + count + (count === 1 ? " contribution" : " contributions");
                    }
                    property int level: typeof modelData === "number" ? 0 : (modelData.level !== undefined ? modelData.level : 0)

                    scale: hover.hovered ? 1.18 : 1
                    border.width: hover.hovered ? 1 : 0
                    border.color: Theme.fg
                    width: root.cellSize
                    height: root.cellSize
                    implicitWidth: root.cellSize
                    implicitHeight: root.cellSize
                    radius: Constants.size3Xs
                    color: {
                        if (root.contributionData.length === 0)
                            return Qt.alpha(Theme.fg, 0.07);

                        switch (level) {
                        case 0:
                            return Qt.alpha(Theme.fg, 0.07);
                        case 1:
                            return Qt.alpha(Theme.accent, 0.35);
                        case 2:
                            return Qt.alpha(Theme.accent, 0.6);
                        case 3:
                            return Qt.alpha(Theme.accent, 0.85);
                        case 4:
                            return Theme.accent;
                        default:
                            return Qt.alpha(Theme.fg, 0.07);
                        }
                    }

                    HoverHandler {
                        id: hover

                        enabled: root.contributionData.length > 0
                        onHoveredChanged: {
                            if (hovered)
                                root.hoveredCell = cell;
                            else if (root.hoveredCell === cell)
                                root.hoveredCell = null;
                        }
                    }

                    Behavior on scale {
                        NumberAnimation {
                            duration: Constants.animFast
                        }

                    }

                }

            }

        }

    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Constants.size2Xl
        visible: flickable.contentX > 4

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: Theme.bgTertiary
            }

            GradientStop {
                position: 1
                color: Qt.alpha(Theme.bgTertiary, 0)
            }

        }

    }

    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Constants.size2Xl
        visible: flickable.contentX < (flickable.contentWidth - flickable.width - 4)

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: Qt.alpha(Theme.bgTertiary, 0)
            }

            GradientStop {
                position: 1
                color: Theme.bgTertiary
            }

        }

    }

}
