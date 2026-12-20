import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core.Services

Item {
    id: session

    readonly property alias running: installer.running
    property bool showConsole: false
    property string output: ""
    property int cursorPosition: 0
    property int droppedRows: 0
    property string action: "install"
    property string status: ""
    property string result: ""
    property int changedCount: -1
    property var viewedResult: null
    property bool windowOpen: false
    property bool inForeground: false
    readonly property string operationTitle: {
        if (action === "update")
            return "System update";

        return action === "remove" ? "Package removal" : "Package installation";
    }
    readonly property string resultTitle: {
        if (!result)
            return "";

        if (result === "success" && changedCount >= 0) {
            if (changedCount === 0)
                return "No selected packages changed";

            const subject = changedCount + (changedCount === 1 ? " package" : " packages");
            return subject + (action === "remove" ? " removed" : " installed");
        }
        return operationTitle + (result === "success" ? " complete" : result === "cancelled" ? " cancelled" : " failed");
    }

    signal finished()
    signal backgroundResult(var outcome)

    function start(action, packages) {
        if (running || (action !== "update" && packages.length === 0))
            return ;

        session.action = action;
        viewedResult = null;
        result = "";
        changedCount = -1;
        output = "";
        cursorPosition = 0;
        droppedRows = 0;
        status = "";
        showConsole = true;
        installer.command = ["/usr/bin/python3", "-B", Quickshell.shellDir + "/Modules/PackageManager/scripts/install_packages.py", SettingsService.aurHelper, action].concat(packages);
        UpdateService.packageOperationRunning = true;
        installer.running = true;
    }

    function sendInput(text) {
        if (running)
            installer.write(JSON.stringify(text) + "\n");

    }

    function interrupt() {
        if (running)
            installer.write(JSON.stringify({
            "interrupt": true
        }) + "\n");

    }

    onWindowOpenChanged: {
        if (!windowOpen) {
            viewedResult = null;
            showConsole = running;
        }
    }

    Process {
        id: installer

        stdinEnabled: true
        onExited: (code) => {
            if (!session.status && code !== 0)
                session.status = "Package installer exited with status " + code + ".";

            if (!session.result)
                session.result = code === 0 ? "success" : "error";

            UpdateService.packageOperationRunning = false;
            if (!session.windowOpen)
                session.showConsole = false;

            session.finished();
            if (!session.inForeground)
                session.backgroundResult({
                "title": session.resultTitle,
                "status": session.status,
                "output": session.output,
                "result": session.result
            });

        }

        stdout: SplitParser {
            onRead: (line) => {
                try {
                    const message = JSON.parse(line);
                    if (typeof message.output === "string")
                        session.output = message.output;

                    if (typeof message.droppedRows === "number")
                        session.droppedRows = message.droppedRows;

                    if (typeof message.cursor === "number")
                        session.cursorPosition = message.cursor;

                    if (typeof message.status === "string")
                        session.status = message.status;

                    if (typeof message.result === "string")
                        session.result = message.result;

                    if (typeof message.changed === "number")
                        session.changedCount = message.changed;

                } catch (error) {
                    console.warn("Package installer output:", error);
                }
            }
        }

        stderr: SplitParser {
            onRead: (line) => {
                session.status = line;
            }
        }

    }

}
