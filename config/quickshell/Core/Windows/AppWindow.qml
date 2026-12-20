import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Components
import qs.Core.Services

FloatingWindow {
    id: root

    property Item searchInput: null
    readonly property Item focusedItem: innerLayout.Window.window?.activeFocusItem ?? null
    readonly property bool canSearch: isOpen && searchInput !== null && searchInput.visible && searchInput.enabled

    function focusAppSearch() {
        if (canSearch) {
            searchInput.forceActiveFocus();
            searchInput.selectAll();
        }
    }

    Shortcut {
        sequences: [StandardKey.Find]
        enabled: root.canSearch
        onActivated: root.focusAppSearch()
    }

    Shortcut {
        sequence: "/"
        enabled: root.canSearch && !(root.focusedItem instanceof TextInput) && !(root.focusedItem instanceof TextEdit)
        onActivated: root.focusAppSearch()
    }

    property string widgetId: ""
    property string windowTitle: ""
    property string windowIcon: ""
    default property alias content: innerLayout.data
    property color backgroundColor: Theme.opaqueBg
    property int contentPadding: Constants.sizeLg
    property bool isOpen: false
    property bool _windowVisible: false

    signal windowClosed()
    signal fullyClosed()
    signal windowReadyForFocus()

    function triggerDelayedFocus() {
        focusDelayTimer.start();
    }

    title: windowTitle
    color: backgroundColor
    visible: _windowVisible
    onClosed: {
        isOpen = false;
    }
    onIsOpenChanged: {
        if (isOpen) {
            root._windowVisible = true;
            focusDelayTimer.start();
        } else {
            root._windowVisible = false;
            root.windowClosed();
            root.fullyClosed();
        }
    }

    Timer {
        id: focusDelayTimer

        interval: 50
        repeat: false
        onTriggered: root.windowReadyForFocus()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.contentPadding
        spacing: root.contentPadding > 0 ? Constants.sizeLg : 0
        opacity: root.isOpen ? 1 : 0

        ColumnLayout {
            id: innerLayout

            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: root.contentPadding > 0 ? Constants.sizeLg : 0
        }

        Behavior on opacity {
            NumberAnimation {
                duration: CompositorService.shellAnimationsEnabled ? Constants.animFast : 0
                easing.type: Easing.OutQuad
            }

        }

    }

}
