import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

GridLayout {
    id: root

    property var widget
    property bool isVertical: false
    property bool preloadMedia: false
    property bool mediaEnabled: !isVertical || (widget?.isOpen && widget.bounceProgress >= 1)
    readonly property real leftHeight: profileColumn.implicitHeight + rowSpacing + quote.implicitHeight

    // Keep the first frame ready across openings without decoding during a slide.
    Timer {
        interval: Constants.animFast
        running: root.isVertical && !root.preloadMedia && !root.widget?.isOpen
            && root.widget?.bounceProgress === 0 && AppState.barSlideProgress === 1
        onTriggered: root.preloadMedia = true
    }

    columns: isVertical ? 1 : 2
    rowSpacing: Constants.panelCardSpacing
    columnSpacing: Constants.panelCardSpacing
    implicitWidth: isVertical ? PanelMetrics.dashboardColumnWidth : header.implicitWidth + github.implicitWidth + columnSpacing
    implicitHeight: isVertical ? leftHeight + rowSpacing + activityColumn.implicitHeight : Math.max(leftHeight, activityColumn.implicitHeight)

    ColumnLayout {
        id: profileColumn

        Layout.fillWidth: true
        Layout.fillHeight: !root.isVertical
        Layout.row: 0
        Layout.column: 0
        Layout.preferredWidth: header.implicitWidth
        spacing: root.rowSpacing

        DashboardHeader {
            id: header

            function publishFrame() {
                if (width <= 0 || bannerHeight <= 0)
                    return;

                if (!root.isVertical) {
                    ProfileService.gamingFrame = Qt.size(width, bannerHeight);
                } else {
                    ProfileService.verticalFrame = Qt.size(width, bannerHeight);
                    ProfileService.verticalStyle = SettingsService.barStyle;
                }
            }

            Component.onCompleted: publishFrame()
            onWidthChanged: publishFrame()
            onBannerHeightChanged: publishFrame()
            onVisibleChanged: if (visible) publishFrame()
            preloadMedia: root.preloadMedia
            mediaEnabled: root.mediaEnabled
            Layout.fillWidth: true
        }

        SystemUsageSummary {
            Layout.fillWidth: true
        }

    }

    ColumnLayout {
        id: activityColumn

        Layout.fillWidth: true
        Layout.fillHeight: !root.isVertical
        Layout.row: root.isVertical ? 1 : 0
        Layout.column: root.isVertical ? 0 : 1
        Layout.rowSpan: root.isVertical ? 1 : 2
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

        Layout.row: root.isVertical ? 2 : 1
        Layout.column: 0
        Layout.fillWidth: true
    }

}
