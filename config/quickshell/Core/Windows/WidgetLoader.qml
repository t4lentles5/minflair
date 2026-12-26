import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    property string widgetId: ""
    property Component sourceComponent
    property bool enabled: true
    property bool exclusive: true
    property bool _isInternalActive: false
    readonly property bool shouldLoadWindow: enabled && !AppState.isBarOverlayWidget(widgetId)
    readonly property bool _isActive: shouldLoadWindow && (exclusive ? AppState.isWidgetOpen(widgetId) : _isInternalActive)
    property bool keepLoaded: false
    property bool _fullyClosed: true
    property bool _pendingOpen: false
    property alias item: loader.item

    function unloadIfClosed() {
        if (_fullyClosed && !keepLoaded)
            loader.active = false;

    }

    // keepLoaded can depend on loader.item, so release it after the binding settles.
    onKeepLoadedChanged: {
        if (!keepLoaded && _fullyClosed)
            Qt.callLater(unloadIfClosed);

    }
    on_IsActiveChanged: {
        if (widgetId === "")
            return ;

        if (_isActive) {
            _fullyClosed = false;
            loader.active = true;
            if (loader.status === Loader.Ready && loader.item)
                loader.item.isOpen = true;

        } else {
            if (loader.item)
                loader.item.isOpen = false;

        }
    }
    Component.onCompleted: {
        if (root.widgetId !== "")
            socketCleanupProc.running = true;

    }
    Component.onDestruction: {
        server.active = false;
    }

    Process {
        id: socketCleanupProc

        command: ["rm", "-f", "/tmp/quickshell_" + root.widgetId]
        onExited: {
            if (root.widgetId !== "")
                server.active = true;

        }
    }

    Connections {
        // Loading a heavy QML window while the island collapses makes
        // the close animation stutter. Open it once the animation ends.

        function onToggleWidget(id) {
            if (root.widgetId === "" || id !== root.widgetId)
                return ;

            if (root._pendingOpen) {
                root._pendingOpen = false;
                return ;
            }
            if (root._isInternalActive) {
                root._isInternalActive = false;
                return ;
            }
            if (AppState.islandClosing) {
                root._pendingOpen = true;
                return ;
            }
            root._isInternalActive = true;
        }

        function onOpenWidget(id) {
            if (root.widgetId === "" || id !== root.widgetId)
                return ;

            if (root._isInternalActive)
                return ;

            if (AppState.islandClosing)
                root._pendingOpen = true;
            else
                root._isInternalActive = true;
        }

        function onIslandClosingChanged() {
            if (AppState.islandClosing || !root._pendingOpen)
                return ;

            root._pendingOpen = false;
            root._isInternalActive = true;
        }

        target: AppState
        enabled: root.enabled && !root.exclusive && root.shouldLoadWindow
    }

    Loader {
        id: loader

        anchors.fill: parent
        active: false
        sourceComponent: root.sourceComponent
        onStatusChanged: {
            if (status === Loader.Ready && root._isActive && item)
                item.isOpen = true;

        }

        Connections {
            function onFullyClosed() {
                root._fullyClosed = true;
                root.unloadIfClosed();
                if (!root.exclusive)
                    root._isInternalActive = false;

                AppState.closeWidget(root.widgetId);
            }

            target: loader.item
            ignoreUnknownSignals: true
        }

    }

    SocketServer {
        id: server

        path: root.widgetId !== "" ? "/tmp/quickshell_" + root.widgetId : ""
        active: false

        handler: Component {
            Socket {
                onConnectedChanged: {
                    if (connected) {
                        AppState.toggleWidget(root.widgetId);
                        Qt.callLater(() => {
                            connected = false;
                        });
                    }
                }
            }

        }

    }

}
