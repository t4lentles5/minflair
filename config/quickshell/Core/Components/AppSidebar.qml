import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Services

Rectangle {
    id: root

    property bool showSearch: true
    property bool showFooter: true
    property alias search: searchSlot.data
    property alias footer: footerSlot.data
    default property alias content: rows.data

    function scrollToTop() {
        navigation.contentY = 0;
    }

    Layout.preferredWidth: PanelMetrics.appSidebarWidth
    Layout.minimumWidth: PanelMetrics.appSidebarWidth
    Layout.maximumWidth: PanelMetrics.appSidebarWidth
    Layout.fillHeight: true
    color: Theme.bgTertiary

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Constants.sizeLg
        spacing: Constants.sizeLg

        ColumnLayout {
            id: searchSlot

            Layout.fillWidth: true
            visible: root.showSearch && children.length > 0
        }

        Flickable {
            id: navigation

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: rows.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: rows

                width: navigation.width
                spacing: 0
            }

            ScrollIndicator.vertical: ScrollIndicator {
            }

        }

        ColumnLayout {
            id: footerSlot

            Layout.fillWidth: true
            visible: root.showFooter && children.length > 0
        }

    }

}
