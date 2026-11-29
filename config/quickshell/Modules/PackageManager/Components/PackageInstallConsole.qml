import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Rectangle {
    id: consoleView

    required property PackageInstallSession session
    readonly property bool interactive: session.running && !session.viewedResult
    readonly property string resultTitle: session.viewedResult ? session.viewedResult.title : session.resultTitle
    readonly property string resultStatus: session.viewedResult ? session.viewedResult.status : session.status
    readonly property string resultKind: session.viewedResult ? session.viewedResult.result : session.result
    readonly property string output: session.viewedResult ? session.viewedResult.output : session.output
    property bool cursorLit: true

    function followCursor() {
        cursorLit = true;
        if (!interactive || session.cursorPosition < 0)
            return ;

        const viewport = terminalScroll.contentItem;
        const caret = terminal.positionToRectangle(Math.min(terminal.length, session.cursorPosition));
        viewport.contentX = Math.max(0, Math.min(caret.x, Math.max(viewport.contentX, caret.x + 4 - viewport.width)));
        const targetY = Math.max(0, Math.min(caret.y, Math.max(viewport.contentY, caret.y + caret.height - viewport.height)));
        if (targetY !== viewport.contentY) {
            terminalScrollAnimation.stop();
            // Keep prompts immediately visible after a large burst of output.
            if (Math.abs(targetY - viewport.contentY) <= caret.height * 3 && Constants.durationFactor > 0) {
                terminalScrollAnimation.to = targetY;
                terminalScrollAnimation.start();
            } else {
                viewport.contentY = targetY;
            }
        }
    }

    function focusTerminal() {
        if (interactive) {
            terminal.forceActiveFocus();
            Qt.callLater(followCursor);
        }
    }

    onInteractiveChanged: {
        terminal.deselect();
        if (interactive && visible)
            focusTerminal();

    }
    color: Theme.opaqueBg
    visible: session.showConsole
    onVisibleChanged: {
        if (visible)
            focusTerminal();
        else
            terminal.deselect();
    }

    NumberAnimation {
        id: terminalScrollAnimation

        target: terminalScroll.contentItem
        property: "contentY"
        duration: Math.min(100, Constants.animFast)
        easing.type: Easing.OutQuad
    }

    Connections {
        function onCursorPositionChanged() {
            Qt.callLater(consoleView.followCursor);
        }

        target: consoleView.session
    }

    Timer {
        interval: 550
        repeat: true
        running: consoleView.visible && consoleView.interactive && terminal.activeFocus
        onTriggered: consoleView.cursorLit = !consoleView.cursorLit
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Constants.sizeLg
        spacing: Constants.sizeXl

        RowLayout {
            Layout.fillWidth: true
            spacing: Constants.sizeSm

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Constants.size2Xs

                Label {
                    Layout.fillWidth: true
                    text: consoleView.interactive ? consoleView.session.operationTitle + "…" : consoleView.resultTitle
                    color: consoleView.resultKind === "success" ? Theme.accent : Theme.fg
                    font.bold: true
                    wrapMode: Text.Wrap
                }

                Label {
                    Layout.fillWidth: true
                    visible: text !== "" && text.replace(/\.$/, "") !== consoleView.resultTitle
                    text: consoleView.resultStatus
                    color: Theme.muted
                    wrapMode: Text.Wrap
                }

            }

            ThemedButton {
                text: "Interrupt"
                visible: consoleView.interactive
                onClicked: {
                    consoleView.session.interrupt();
                    consoleView.focusTerminal();
                }
            }

            ThemedButton {
                text: consoleView.session.running ? "Back to operation" : "Done"
                visible: !consoleView.interactive
                onClicked: {
                    consoleView.session.viewedResult = null;
                    consoleView.session.showConsole = consoleView.session.running;
                }
            }

        }

        Card {
            id: terminalPanel

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentPadding: Constants.sizeMd
            cardRadius: Constants.sizeLg
            backgroundColor: Theme.bgTertiary
            borderColor: Theme.accent
            onVisibleChanged: {
                terminalScrollAnimation.stop();
                if (visible)
                    terminalPanelReveal.restart();

            }

            NumberAnimation {
                id: terminalPanelReveal

                target: terminalPanel
                property: "opacity"
                from: 0
                to: 1
                duration: Constants.animFast
                easing.type: Easing.OutQuad
            }

            ScrollView {
                id: terminalScroll

                anchors.fill: parent
                clip: true

                TextArea {
                    id: terminal

                    text: consoleView.output
                    color: Theme.fg
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.opaqueBg
                    font.family: SettingsService.kittyFontFamily
                    font.pointSize: Math.round(10 * SettingsService.fontScale)
                    readOnly: true
                    selectByMouse: true
                    wrapMode: TextEdit.NoWrap
                    textFormat: TextEdit.PlainText
                    background: null
                    padding: Constants.size2Xs
                    onTextChanged: Qt.callLater(consoleView.followCursor)
                    onActiveFocusChanged: consoleView.cursorLit = true
                    Keys.priority: Keys.BeforeItem
                    Keys.onPressed: (event) => {
                        if (!consoleView.interactive)
                            return ;

                        const control = event.modifiers & Qt.ControlModifier;
                        const shift = event.modifiers & Qt.ShiftModifier;
                        if (control && shift && event.key === Qt.Key_C) {
                            terminal.copy();
                            event.accepted = true;
                            return ;
                        }
                        if (control && event.key === Qt.Key_C) {
                            consoleView.session.interrupt();
                            event.accepted = true;
                            return ;
                        }
                        const keys = {
                            [Qt.Key_Return]: "\r",
                            [Qt.Key_Enter]: "\r",
                            [Qt.Key_Tab]: "\t",
                            [Qt.Key_Backtab]: "\x1b[Z",
                            [Qt.Key_Backspace]: "\x7f",
                            [Qt.Key_Escape]: "\x1b",
                            [Qt.Key_Left]: "\x1b[D",
                            [Qt.Key_Right]: "\x1b[C",
                            [Qt.Key_Up]: "\x1b[A",
                            [Qt.Key_Down]: "\x1b[B",
                            [Qt.Key_Home]: "\x1b[H",
                            [Qt.Key_End]: "\x1b[F",
                            [Qt.Key_Delete]: "\x1b[3~",
                            [Qt.Key_PageUp]: "\x1b[5~",
                            [Qt.Key_PageDown]: "\x1b[6~"
                        };
                        let input = control && event.key >= Qt.Key_A && event.key <= Qt.Key_Z ? String.fromCharCode(event.key - Qt.Key_A + 1) : keys[event.key] || event.text;
                        if (event.modifiers & Qt.AltModifier && input)
                            input = "\x1b" + input;

                        if (input) {
                            consoleView.session.sendInput(input);
                            event.accepted = true;
                        }
                    }

                    Rectangle {
                        readonly property rect caret: terminal.positionToRectangle(Math.min(terminal.length, Math.max(0, consoleView.session.cursorPosition)))

                        x: caret.x
                        y: caret.y
                        width: terminal.activeFocus ? 2 : 1
                        height: caret.height
                        color: Theme.accent
                        visible: consoleView.interactive && consoleView.session.cursorPosition >= 0 && (!terminal.activeFocus || consoleView.cursorLit)
                    }

                }

            }

        }

    }

}
