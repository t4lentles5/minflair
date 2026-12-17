import QtQuick
import QtQuick.Layouts
import qs.Core

GridLayout {
    id: root

    property var widget
    property bool isVertical: false
    readonly property real bodyHeight: isVertical ? header.implicitHeight + usage.implicitHeight + github.implicitHeight + updates.implicitHeight + 3 * rowSpacing : Math.max(header.implicitHeight, github.implicitHeight) + rowSpacing + Math.max(usage.implicitHeight, updates.implicitHeight)

    columns: isVertical ? 1 : 2
    rowSpacing: Constants.panelCardSpacing
    columnSpacing: Constants.panelCardSpacing
    implicitWidth: isVertical ? 440 : header.implicitWidth + github.implicitWidth + columnSpacing
    implicitHeight: bodyHeight + quote.implicitHeight + rowSpacing

    DashboardHeader {
        id: header

        inlineProfile: !root.isVertical
        Layout.row: 0
        Layout.column: 0
        Layout.alignment: Qt.AlignTop
        Layout.fillWidth: true
    }

    SystemUsageSummary {
        id: usage

        Layout.row: 1
        Layout.column: 0
        Layout.fillWidth: true
    }

    GithubWidget {
        id: github

        Layout.row: root.isVertical ? 2 : 0
        Layout.column: root.isVertical ? 0 : 1
        Layout.fillHeight: !root.isVertical
        Layout.fillWidth: true
    }

    UpdatesCard {
        id: updates

        Layout.row: root.isVertical ? 3 : 1
        Layout.column: root.isVertical ? 0 : 1
        Layout.fillHeight: !root.isVertical
        Layout.fillWidth: true
    }

    QuoteWidget {
        id: quote

        Layout.row: root.isVertical ? 4 : 2
        Layout.column: 0
        Layout.columnSpan: root.columns
        Layout.fillWidth: true
    }

}
