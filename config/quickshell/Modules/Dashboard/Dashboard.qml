import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Services
import qs.Core.Windows

Item {
    id: root

    readonly property Item blurItem: contentLoader.item?.blurItem ?? null

    property string widgetId: "dashboard"
    property bool isOpen: false
    readonly property bool _visible: contentLoader.item ? contentLoader.item._visible : false

    signal widgetOpened()
    signal widgetClosed()
    signal fullyClosed()

    onIsOpenChanged: {
        if (contentLoader.item)
            contentLoader.item.isOpen = isOpen;
    }

    Loader {
        id: contentLoader

        anchors.fill: parent
        // Prepare the layout before the first slide, then reuse it in Convex.
        // Release paused decoders only after the incoming bar has settled.
        active: false
        Binding on active {
            when: root.enabled || AppState.barSlideProgress === 1
            value: root.enabled
            restoreMode: Binding.RestoreNone
        }
        asynchronous: !root.isOpen
        sourceComponent: sidebarComponent
        onLoaded: item.isOpen = root.isOpen
    }

    Connections {
        function onWidgetOpened() {
            root.widgetOpened();
        }

        function onWidgetClosed() {
            root.widgetClosed();
        }

        function onFullyClosed() {
            root.fullyClosed();
        }

        target: contentLoader.item
        ignoreUnknownSignals: true
    }

    // SidebarWindow for convex mode (left side, vertical)
    Component {
        id: sidebarComponent

        SidebarWindow {
            id: sidebarWindow

            widgetId: root.widgetId
            anchors.fill: parent
            convexShadow: true
            positionAtLeft: true
            backgroundColor: Theme.bg
            preferredWidth: sideContent.implicitWidth + (Constants.sizeLg * 2) + Constants.sizeXs
            contentHeight: sideContent.implicitHeight

            Flickable {
                id: sideFlickable

                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitWidth: sideContent.implicitWidth
                implicitHeight: sideContent.implicitHeight
                contentWidth: width
                contentHeight: sideContent.implicitHeight
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds

                DashboardContent {
                    id: sideContent

                    width: sideFlickable.width
                    widget: sidebarWindow
                    isVertical: true
                }

                ScrollIndicator.vertical: ScrollIndicator {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    visible: sideFlickable.contentHeight > sideFlickable.height
                }

            }

        }

    }
}
