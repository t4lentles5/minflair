import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Core.Utils

Item {
    id: root

    property color bgColor: Theme.bgSecondary
    property bool compact: false
    property int customHeight: compact ? 20 : SettingsService.barWidgetHeight
    property real containerPadding: compact ? 8 : 10
    property int dotSpacing: compact ? 5 : 6
    readonly property int dotHeight: compact ? 6 : 8
    readonly property int activePillWidth: compact ? 18 : 24
    readonly property bool usesNumberedWorkspaces: CompositorService.isHyprland
    readonly property string outputName: QsWindow.window?.screen?.name ?? ""
    readonly property var workspaces: CompositorService.workspacesForOutput(outputName)
    readonly property var activeWsId: CompositorService.activeWorkspaceForOutput(outputName)
    readonly property int maxOccupiedWsId: workspaces.reduce((maxId, workspace) => {
        return workspace.hasWindows ? Math.max(maxId, workspace.position) : maxId;
    }, 1)
    readonly property int visibleWorkspaceCount: Math.min(SettingsService.numberOfWorkspaces, Math.max(Math.max(activeWsId, maxOccupiedWsId) + 1, 5))

    function handleWheel(wheel) {
        if (activeWsId === null || wheel.angleDelta.y === 0)
            return;

        const direction = wheel.angleDelta.y > 0 ? -1 : 1;
        if (usesNumberedWorkspaces) {
            const targetId = activeWsId + direction;
            if (targetId >= 1 && targetId <= 10)
                CompositorService.focusWorkspace(targetId);
        } else {
            const activeIndex = workspaces.findIndex(workspace => workspace.id === activeWsId);
            const target = workspaces[activeIndex + direction];
            if (activeIndex >= 0 && target)
                CompositorService.focusWorkspace(target.id);
        }
    }

    implicitHeight: customHeight
    height: customHeight
    Layout.preferredHeight: customHeight
    Layout.preferredWidth: implicitWidth
    Layout.alignment: Qt.AlignVCenter
    implicitWidth: Math.round(hLayout.implicitWidth + (root.bgColor === "transparent" ? 0 : (containerPadding * 2)))
    width: implicitWidth

    Rectangle {
        id: bgContainer

        anchors.fill: parent
        color: root.bgColor
        radius: DisplayProfileService.gameModeActive ? 0 : height / 2
        visible: root.bgColor !== "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Constants.animFast
            }

        }

    }

    MouseArea {
        id: wheelArea

        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => {
            return root.handleWheel(wheel);
        }
    }

    Row {
        id: hLayout

        anchors.centerIn: parent
        spacing: root.dotSpacing

        Repeater {
            model: root.usesNumberedWorkspaces ? SettingsService.numberOfWorkspaces : root.workspaces.length

            Item {
                id: wsSlot

                readonly property var workspace: root.usesNumberedWorkspaces
                    ? root.workspaces.find(entry => entry.position === index + 1)
                    : root.workspaces[index]
                readonly property var wsId: root.usesNumberedWorkspaces ? index + 1 : workspace?.id
                readonly property bool isVisibleSlot: !root.usesNumberedWorkspaces || wsId <= root.visibleWorkspaceCount
                readonly property bool isActive: root.activeWsId === wsId
                readonly property bool hasWindows: workspace?.hasWindows ?? false
                readonly property bool isHovered: mouseAreaH.containsMouse

                visible: opacity > 0.001
                opacity: isVisibleSlot ? 1 : 0
                height: root.dotHeight
                width: isActive ? root.activePillWidth : root.dotHeight

                Rectangle {
                    id: dotItem

                    anchors.centerIn: parent
                    height: root.dotHeight
                    width: parent.width
                    radius: DisplayProfileService.gameModeActive ? 0 : height / 2
                    color: {
                        if (wsSlot.isActive)
                            return Theme.accent;

                        if (wsSlot.hasWindows)
                            return wsSlot.isHovered ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.95) : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.65);

                        return wsSlot.isHovered ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.45) : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.22);
                    }
                    scale: mouseAreaH.pressed ? 0.85 : (wsSlot.isHovered && !wsSlot.isActive ? 1.2 : 1)

                    property real accentMix: wsSlot.isActive ? 1 : 0
                    Behavior on accentMix {
                        NumberAnimation {
                            duration: Constants.animNormal
                            easing.type: Easing.InOutSine
                        }
                    }

                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: dotItem.color }
                        GradientStop {
                            position: 1
                            color: Qt.tint(dotItem.color, Qt.alpha(Theme.accentComplementary, dotItem.accentMix))
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Constants.animNormal
                            easing.type: Easing.InOutSine
                        }

                    }

                    Behavior on scale {
                        NumberAnimation {
                            duration: Constants.animFast
                            easing.type: Easing.OutQuad
                        }

                    }

                }

                MouseArea {
                    id: mouseAreaH

                    anchors.centerIn: parent
                    width: Math.max(parent.width, 14)
                    height: Math.max(parent.height, 18)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: CompositorService.focusWorkspace(wsSlot.wsId)
                    onWheel: (wheel) => {
                        return root.handleWheel(wheel);
                    }
                }

                Behavior on width {
                    NumberAnimation {
                        duration: Constants.animNormal
                        easing.type: Easing.InOutSine
                    }

                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Constants.animFast
                    }

                }

            }

        }

    }
}
