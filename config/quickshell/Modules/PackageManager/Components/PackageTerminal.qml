import QtQuick
import QtQuick.Controls
import qs.Core
import qs.Core.Components
import qs.Core.Services

Flickable {
    id: view

    required property string output
    required property int cursorOffset
    required property int droppedRows
    required property bool acceptingInput
    property bool following: true
    property int renderedRowsDropped: 0
    property int renderedCursor: -1
    property bool cursorLit: true
    readonly property real endY: Math.max(0, contentHeight - height)

    signal inputPressed(var event)

    function focusTerminal() {
        terminal.forceActiveFocus();
    }

    function resume() {
        cancelFlick();
        following = true;
        Qt.callLater(trackOutput);
    }

    function resetView() {
        scroll.stop();
        cancelFlick();
        terminal.deselect();
        renderedRowsDropped = droppedRows;
        following = true;
        contentX = 0;
        contentY = 0;
        Qt.callLater(render);
    }

    function scheduleRender() {
        if (visible && !batch.running)
            batch.start();

    }

    // The PTY sends snapshots, including in-place rewrites of progress lines.
    // Keep the common prefix so selections and earlier text survive updates.
    function render() {
        if (!visible)
            return ;

        const removed = droppedRows - renderedRowsDropped;
        renderedRowsDropped = droppedRows;
        if (removed > 0 && terminal.length) {
            const lineHeight = terminal.positionToRectangle(0).height;
            const old = terminal.text;
            let cut = 0;
            for (let row = 0; row < removed && cut < old.length; ++row) {
                const end = old.indexOf("\n", cut);
                cut = end < 0 ? old.length : end + 1;
            }
            terminal.remove(0, cut);
            scroll.stop();
            contentY = Math.max(0, contentY - removed * lineHeight);
        }
        const before = terminal.text;
        if (before !== output) {
            let start = 0;
            const limit = Math.min(before.length, output.length);
            while (start < limit && before[start] === output[start])++start
            if (start < before.length) {
                start = start === 0 ? 0 : before.lastIndexOf("\n", start - 1) + 1;
                terminal.remove(start, terminal.length);
            }
            if (start < output.length)
                terminal.insert(start, output.slice(start));

        }
        renderedCursor = cursorOffset;
        cursorLit = true;
        Qt.callLater(trackOutput);
    }

    function trackOutput() {
        if (!visible || !following || moving || vertical.pressed || horizontal.pressed)
            return ;

        if (acceptingInput && renderedCursor >= 0) {
            const caret = caretMarker.rect;
            contentX = Math.max(0, Math.min(caret.x, Math.max(contentX, caret.x + Constants.size2Xs - width)));
        }
        if (scroll.running && scroll.to === endY)
            return ;

        scroll.stop();
        if (contentY === endY)
            return ;

        if (!Constants.durationFactor || contentY > endY) {
            contentY = endY;
            return ;
        }
        scroll.to = endY;
        scroll.start();
    }

    function manualScroll() {
        scroll.stop();
        following = false;
    }

    function finishScroll() {
        following = atYEnd;
    }

    function copySelection() {
        terminal.copy();
    }

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: Math.max(width, terminal.implicitWidth)
    contentHeight: Math.max(height, terminal.implicitHeight)
    onMovementStarted: manualScroll()
    onMovementEnded: finishScroll()
    onWidthChanged: Qt.callLater(trackOutput)
    onHeightChanged: Qt.callLater(trackOutput)
    onContentHeightChanged: Qt.callLater(trackOutput)
    onOutputChanged: scheduleRender()
    onCursorOffsetChanged: scheduleRender()
    onDroppedRowsChanged: scheduleRender()
    onVisibleChanged: {
        if (visible) {
            resetView();
        } else {
            batch.stop();
            scroll.stop();
            terminal.deselect();
        }
    }
    Component.onCompleted: resetView()

    NumberAnimation {
        id: scroll

        target: view
        property: "contentY"
        duration: Constants.animUltraFast
        easing.type: Easing.OutCubic
    }

    Timer {
        id: batch

        interval: Math.max(1, Math.round(Constants.animUltraFast / 2))
        onTriggered: view.render()
    }

    Timer {
        interval: Qt.styleHints.cursorFlashTime / 2
        repeat: true
        running: view.visible && view.acceptingInput && terminal.activeFocus && interval > 0
        onTriggered: view.cursorLit = !view.cursorLit
    }

    TextEdit {
        id: terminal

        width: view.contentWidth
        height: view.contentHeight
        color: Theme.fg
        selectionColor: Theme.accent
        selectedTextColor: Theme.opaqueBg
        font.family: SettingsService.kittyFontFamily
        font.pixelSize: Math.round(Constants.sizeMd * SettingsService.fontScale)
        readOnly: true
        selectByMouse: true
        wrapMode: TextEdit.NoWrap
        textFormat: TextEdit.PlainText
        padding: Constants.size2Xs
        onActiveFocusChanged: view.cursorLit = true
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: (event) => {
            return view.inputPressed(event);
        }

        Rectangle {
            id: caretMarker

            readonly property rect rect: terminal.positionToRectangle(Math.min(terminal.length, Math.max(0, view.renderedCursor)))

            x: rect.x
            y: rect.y
            width: terminal.activeFocus ? Constants.size3Xs : Constants.hairline
            height: rect.height
            color: Theme.accent
            visible: view.acceptingInput && view.renderedCursor >= 0 && (!terminal.activeFocus || view.cursorLit)
        }

    }

    ScrollBar.vertical: ScrollBar {
        id: vertical

        onPressedChanged: pressed ? view.manualScroll() : view.finishScroll()
    }

    ScrollBar.horizontal: ScrollBar {
        id: horizontal
    }

}
