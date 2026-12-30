import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Core.Utils

Item {
    id: root

    property color bgColor: SettingsService.workspaceStyle === "dots" ? Theme.bgSecondary : Qt.alpha(Theme.bg, 0)
    readonly property real horizontalPadding: bgColor.a > 0 ? containerPadding : 0
    property bool compact: false
    property int customHeight: compact ? Constants.barIndicatorHeight : SettingsService.barWidgetHeight
    property real containerPadding: compact ? 8 : 10
    property int dotSpacing: Constants.size2Xs
    readonly property bool circles: !DisplayProfileService.gameModeActive && SettingsService.workspaceStyle !== "dots"
    readonly property bool useKanji: circles && SettingsService.workspaceStyle === "kanji" && !!SettingsService.workspaceKanjiFont
    readonly property int smallDotHeight: Constants.sizeXs - Constants.size3Xs
    readonly property int dotHeight: circles ? Constants.barIndicatorHeight : smallDotHeight
    readonly property int activePillWidth: compact ? Constants.sizeLg + Constants.size3Xs : Constants.size2Xl
    readonly property bool usesNumberedWorkspaces: CompositorService.isHyprland
    readonly property string outputName: QsWindow.window?.screen?.name ?? ""
    readonly property var workspaces: CompositorService.workspacesForOutput(outputName)
    readonly property var activeWsId: CompositorService.activeWorkspaceForOutput(outputName)
    readonly property int maxOccupiedWsId: workspaces.reduce((maxId, workspace) => {
        return workspace.hasWindows ? Math.max(maxId, workspace.position) : maxId;
    }, 1)
    property real availableWidth: Infinity
    readonly property int capacity: Math.max(1, Math.floor((availableWidth - 2 * horizontalPadding + dotSpacing - (circles ? 0 : activePillWidth - dotHeight)) / (dotHeight + dotSpacing)))
    readonly property int currentIndex: usesNumberedWorkspaces ? activeWsId - 1 : workspaces.findIndex(ws => ws.id === activeWsId)
    readonly property int firstIndex: Math.max(0, Math.min(slotCount - capacity, currentIndex - Math.floor(capacity / 2)))
    readonly property int slotCount: usesNumberedWorkspaces ? visibleWorkspaceCount : workspaces.length
    readonly property int visibleWorkspaceCount: Math.min(SettingsService.numberOfWorkspaces, Math.max(Math.max(activeWsId, maxOccupiedWsId) + 1, 5))

    property real animatedPadding: horizontalPadding
    property real circleProgress: circles ? 1 : 0
    readonly property real indicatorHeight: smallDotHeight + (Constants.barIndicatorHeight - smallDotHeight) * circleProgress

    Behavior on animatedPadding {
        NumberAnimation {
            duration: Constants.animFast
            easing.type: Easing.InOutSine
        }
    }
    Behavior on circleProgress {
        NumberAnimation {
            duration: Constants.animFast
            easing.type: Easing.InOutSine
        }
    }

    function kanjiLabel(position) {
        if (position > 99)
            return String(position);

        const digits = "〇一二三四五六七八九";
        const tens = Math.floor(position / 10);
        const units = position % 10;
        return (tens > 1 ? digits[tens] : "") + (tens ? "十" : "") + (units ? digits[units] : "");
    }

    function handleWheel(wheel) {
        if (activeWsId === null || wheel.angleDelta.y === 0)
            return;

        const direction = wheel.angleDelta.y > 0 ? -1 : 1;
        if (usesNumberedWorkspaces) {
            const targetId = activeWsId + direction;
            if (targetId >= 1 && targetId <= SettingsService.numberOfWorkspaces)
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
    implicitWidth: Math.round(hLayout.implicitWidth + 2 * animatedPadding)
    width: implicitWidth

    Rectangle {
        id: bgContainer

        anchors.fill: parent
        color: root.bgColor
        radius: DisplayProfileService.gameModeActive ? 0 : height / 2
        visible: color.a > 0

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

                readonly property int position: index + 1
                readonly property var workspace: root.usesNumberedWorkspaces
                    ? root.workspaces.find(entry => entry.position === index + 1)
                    : root.workspaces[index]
                readonly property var wsId: root.usesNumberedWorkspaces ? index + 1 : workspace?.id
                readonly property bool isVisibleSlot: index >= root.firstIndex && index < Math.min(root.slotCount, root.firstIndex + root.capacity)
                readonly property bool isActive: root.activeWsId === wsId
                readonly property bool hasWindows: workspace?.hasWindows ?? false
                readonly property color ink: isActive ? Theme.accent : hasWindows || isHovered ? Theme.fg : Theme.muted
                readonly property bool isHovered: mouseAreaH.containsMouse

                visible: isVisibleSlot
                opacity: isVisibleSlot ? 1 : 0
                height: root.indicatorHeight
                property real pillWidth: isActive ? root.activePillWidth : root.smallDotHeight
                width: pillWidth + (Constants.barIndicatorHeight - pillWidth) * root.circleProgress

                Rectangle {
                    anchors.centerIn: parent
                    width: wsSlot.pillWidth
                    height: root.smallDotHeight
                    radius: DisplayProfileService.gameModeActive ? 0 : height / 2
                    color: wsSlot.isActive ? Theme.accent : wsSlot.hasWindows ? Theme.fg : Theme.muted
                    opacity: 1 - root.circleProgress
                    visible: opacity > 0
                    scale: dotItem.scale

                    Behavior on color {
                        ColorAnimation { duration: Constants.animNormal }
                    }
                }

                Rectangle {
                    id: dotItem

                    anchors.centerIn: parent
                    height: root.indicatorHeight
                    width: height
                    radius: height / 2
                    color: wsSlot.isHovered ? Theme.bgHover : wsSlot.isActive ? Theme.bgAccent : Theme.bgSecondary
                    opacity: root.circleProgress
                    visible: opacity > 0
                    scale: mouseAreaH.pressed ? Constants.controlPressedScale : 1

                    Repeater {
                        model: 2

                        ThemedText {
                            required property int index
                            readonly property bool kanji: index === 1

                            anchors.centerIn: parent
                            width: Constants.barIndicatorHeight - Constants.size2Xs
                            height: Constants.barIndicatorHeight
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: kanji ? root.kanjiLabel(wsSlot.position) : String(wsSlot.position)
                            color: wsSlot.ink
                            font.family: kanji && SettingsService.workspaceKanjiFont ? SettingsService.workspaceKanjiFont : Constants.fontFamily
                            font.weight: wsSlot.isActive ? Font.Bold : Font.DemiBold
                            fontSizeMode: Text.Fit
                            minimumPixelSize: Constants.sizeXs
                            property real labelOpacity: root.circles && kanji === root.useKanji ? 1 : 0
                            visible: opacity > 0
                            opacity: labelOpacity * root.circleProgress

                            Behavior on labelOpacity {
                                NumberAnimation {
                                    duration: Constants.animFast
                                    easing.type: Easing.InOutSine
                                }
                            }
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
                    width: root.circles ? parent.width : parent.width + root.dotSpacing
                    height: root.customHeight
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: CompositorService.focusWorkspace(wsSlot.wsId)
                    onWheel: (wheel) => {
                        return root.handleWheel(wheel);
                    }
                }

                Behavior on pillWidth {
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
