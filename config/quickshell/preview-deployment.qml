import "Core/Windows"
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    property var notice: null
    readonly property string kind: Quickshell.env("MINFLAIR_PREVIEW") || "update"

    Process {
        running: true
        command: ["python3", Quickshell.shellDir + "/Scripts/system/deployment_notice.py", "preview", root.kind, Quickshell.shellDir + "/../.."]
        onExited: function(exitCode) {
            if (exitCode === 0)
                root.notice = JSON.parse(output.text);
            else
                Qt.exit(exitCode);
        }

        stdout: StdioCollector {
            id: output
        }

    }

    FloatingWindow {
        id: popup

        title: "Minflair Deployment"
        color: content.surface
        implicitWidth: content.preferredWidth
        implicitHeight: content.preferredHeight
        minimumSize: Qt.size(implicitWidth, implicitHeight)
        maximumSize: minimumSize
        visible: root.notice !== null
        onClosed: Qt.quit()

        DeploymentNoticeContent {
            id: content

            anchors.fill: parent
            anchors.margins: windowPadding
            notice: root.notice
            presented: popup.visible
            isNiri: !!Quickshell.env("NIRI_SOCKET") || !Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
            onDismissed: Qt.quit()
        }

    }

}
