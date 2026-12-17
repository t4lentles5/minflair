import QtQuick
import QtQuick.Layouts
import qs.Core

GridLayout {
    id: root

    property var widget
    property bool isVertical: false
    readonly property real bodyHeight: isVertical ? header.implicitHeight + github.implicitHeight + updates.implicitHeight + 2 * rowSpacing : Math.max(header.implicitHeight + rowSpacing + updates.implicitHeight, github.implicitHeight)

    columns: isVertical ? 1 : 2
    rowSpacing: Constants.sizeLg
    columnSpacing: Constants.sizeLg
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

    GithubWidget {
        id: github

        Layout.row: root.isVertical ? 1 : 0
        Layout.column: root.isVertical ? 0 : 1
        Layout.rowSpan: root.isVertical ? 1 : 2
        Layout.fillHeight: !root.isVertical
        Layout.fillWidth: true
    }

    UpdatesCard {
        id: updates

        Layout.row: root.isVertical ? 2 : 1
        Layout.column: 0
        Layout.fillWidth: true
    }

    QuoteWidget {
        id: quote

        Layout.row: root.isVertical ? 3 : 2
        Layout.column: 0
        Layout.columnSpan: root.columns
        Layout.fillWidth: true
    }

}
