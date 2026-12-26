import QtQuick
import Quickshell
import Quickshell.Io

// Only video needs a separate still for image-only consumers.
Process {
    id: root

    required property string path
    readonly property bool video: /\.(mp4|webm)$/i.test(path)
    readonly property string still: video ? (result.path === path ? result.frame : "") : path
    readonly property string url: still ? "file://" + still.split("/").map(encodeURIComponent).join("/") : ""
    property var result: ({
    })

    function refresh() {
        if (running || !video || result.path === path)
            return ;

        command = ["python3", Quickshell.shellDir + "/Scripts/theme/theme_extractors/image_utils.py", path];
        running = true;
    }

    Component.onCompleted: refresh()
    onPathChanged: Qt.callLater(refresh)
    onExited: (code) => {
        result = {
            "path": command[2],
            "frame": code === 0 ? output.text.trim() : ""
        };
        if (command[2] !== path)
            Qt.callLater(refresh);

    }

    stdout: StdioCollector {
        id: output
    }

}
