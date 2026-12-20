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

    function focusTerminal() {
        if (interactive)
            terminal.focusTerminal();

    }

    color: Theme.opaqueBg
    visible: session.showConsole
    onVisibleChanged: {
        if (visible)
            Qt.callLater(focusTerminal);

    }
    onInteractiveChanged: {
        if (interactive && visible)
            Qt.callLater(focusTerminal);

    }

    Connections {
        function onViewedResultChanged() {
            terminal.resetView();
        }

        target: consoleView.session
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Constants.sizeLg
        spacing: Constants.sizeLg

        RowLayout {
            Layout.fillWidth: true
            spacing: Constants.sizeSm

            SvgIcon {
                icon: "terminal-2"
                iconSize: Constants.size2Xl
                iconColor: Theme.accent
                flat: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Constants.size2Xs

                ThemedText {
                    Layout.fillWidth: true
                    text: consoleView.interactive ? consoleView.session.operationTitle : consoleView.resultTitle
                    color: consoleView.resultKind === "success" ? Theme.accent : Theme.fg
                    customSize: Constants.sizeXl
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                }

                ThemedText {
                    Layout.fillWidth: true
                    visible: text !== "" && text.replace(/\.$/, "") !== consoleView.resultTitle
                    text: consoleView.resultStatus
                    color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                    wrapMode: Text.Wrap
                }

            }

            ThemedButton {
                text: "Interrupt"
                icon: "player-stop"
                visible: consoleView.interactive
                onClicked: {
                    consoleView.session.interrupt();
                    consoleView.focusTerminal();
                }
            }

            ThemedButton {
                icon: consoleView.session.running ? "terminal-2" : "check"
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
            borderColor: Theme.border
            onVisibleChanged: {
                if (visible)
                    reveal.restart();

            }

            NumberAnimation {
                id: reveal

                target: terminalPanel
                property: "opacity"
                from: 0
                to: 1
                duration: Constants.animFast
                easing.type: Easing.OutQuad
            }

            PackageTerminal {
                id: terminal

                anchors.fill: parent
                output: consoleView.output
                cursorOffset: consoleView.session.cursorPosition
                droppedRows: consoleView.session.viewedResult ? 0 : consoleView.session.droppedRows
                acceptingInput: consoleView.interactive
                onInputPressed: (event) => {
                    if (!consoleView.interactive)
                        return ;

                    const control = event.modifiers & Qt.ControlModifier;
                    const shift = event.modifiers & Qt.ShiftModifier;
                    if (control && shift && event.key === Qt.Key_C) {
                        terminal.copySelection();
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
                        terminal.resume();
                        consoleView.session.sendInput(input);
                        event.accepted = true;
                    }
                }
            }

            SvgIconButton {
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.margins: Constants.sizeXs
                icon: "chevron-down"
                bgColor: Theme.opaqueBg
                border.width: Constants.hairline
                border.color: Theme.border
                Accessible.name: "Jump to latest output"
                visible: !terminal.following && !terminal.atYEnd
                onClicked: {
                    terminal.resume();
                    consoleView.focusTerminal();
                }
            }

        }

    }

}
