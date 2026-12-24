import QtQuick
import QtQuick.Layouts
import qs.Core

GridLayout {
    id: root

    property var widget
    property bool isVertical: false
    property bool preloadMedia: false
    property bool mediaEnabled: !isVertical || !widget?.isOpen || widget.bounceProgress >= 1
    readonly property real bodyHeight: isVertical ? profileColumn.implicitHeight + activityColumn.implicitHeight + rowSpacing : Math.max(profileColumn.implicitHeight, activityColumn.implicitHeight)

    columns: isVertical ? 1 : 2
    rowSpacing: Constants.panelCardSpacing
    columnSpacing: Constants.panelCardSpacing
    implicitWidth: isVertical ? 440 : header.implicitWidth + github.implicitWidth + columnSpacing
    implicitHeight: bodyHeight + quote.implicitHeight + rowSpacing

    ColumnLayout {
        id: profileColumn

        Layout.fillWidth: true
        Layout.fillHeight: !root.isVertical
        Layout.preferredWidth: header.implicitWidth
        spacing: root.rowSpacing

        DashboardHeader {
            id: header

            inlineProfile: !root.isVertical
            preloadMedia: root.preloadMedia
            mediaEnabled: root.mediaEnabled
            Layout.fillWidth: true
            Layout.fillHeight: inlineProfile
        }

        SystemUsageSummary {
            Layout.fillWidth: true
        }

    }

    ColumnLayout {
        id: activityColumn

        Layout.fillWidth: true
        Layout.fillHeight: !root.isVertical
        Layout.preferredWidth: github.implicitWidth
        spacing: root.rowSpacing

        GithubWidget {
            id: github

            Layout.fillWidth: true
            Layout.fillHeight: !root.isVertical
        }

        UpdatesCard {
            Layout.fillWidth: true
        }

    }

    QuoteWidget {
        id: quote

        Layout.columnSpan: root.columns
        Layout.fillWidth: true
    }

}
