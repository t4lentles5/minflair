import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.Core
import qs.Core.Components

Rectangle {
    id: root

    required property var node
    property var nodeProperties: node && node.properties ? node.properties : ({
    })
    property string appId: nodeProperties["application.id"] || nodeProperties["application.process.binary"] || ""
    property string appName: nodeProperties["application.name"] || nodeProperties["media.name"] || nodeProperties["node.description"] || (node ? node.name : "Audio stream")
    property string mediaTitle: nodeProperties["media.title"] || ""
    property string appIcon: {
        const desktopId = appId.endsWith(".desktop") ? appId : appId + ".desktop";
        const entry = appId ? (DesktopEntries.byId(desktopId) || DesktopEntries.heuristicLookup(appId)) : null;
        const iconName = (entry && entry.icon) || nodeProperties["application.icon-name"] || appId;
        return iconName ? (Quickshell.iconPath(iconName, true) || "") : "";
    }
    readonly property var audio: node ? node.audio : null
    readonly property bool muted: audio ? audio.muted : false
    readonly property int volume: audio ? Math.round(audio.volume * 100) : 0

    implicitHeight: row.implicitHeight + Constants.sizeLg
    radius: Constants.sizeSm
    color: hover.hovered ? Theme.bgSecondary : "transparent"

    HoverHandler {
        id: hover
    }

    PwObjectTracker {
        objects: root.node ? [root.node] : []
    }

    RowLayout {
        id: row

        anchors.fill: parent
        anchors.margins: Constants.sizeXs
        spacing: Constants.sizeXs

        Item {
            Layout.preferredWidth: Constants.size3Xl
            Layout.fillHeight: true

            Image {
                id: appImage

                anchors.centerIn: parent
                width: Constants.size3Xl
                height: width
                source: root.appIcon
                sourceSize: Qt.size(width, height)
                visible: status === Image.Ready
                opacity: root.muted ? 0.45 : 1
            }

            SvgIcon {
                anchors.centerIn: parent
                icon: "music"
                iconSize: Constants.sizeXl
                iconColor: root.muted ? Theme.muted : Theme.fg
                flat: true
                visible: !appImage.visible
            }

        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0

            ThemedText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: root.appName
                color: root.muted ? Theme.muted : Theme.fg
                elide: Text.ElideRight
                font.bold: true
            }

            ThemedText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                visible: root.mediaTitle !== "" && root.mediaTitle !== root.appName
                text: root.mediaTitle
                color: Theme.muted
                elide: Text.ElideRight
            }

            ThemedSlider {
                Layout.fillWidth: true
                compact: true
                value: root.volume
                isMuted: root.muted
                onMoved: (val) => {
                    if (root.audio)
                        root.audio.volume = val / 100;

                }
            }

        }

        SvgIconButton {
            id: muteButton

            flat: true
            icon: root.muted ? "volume-off" : "volume"
            iconColor: root.muted ? Theme.muted : Theme.fg
            onClicked: {
                if (root.audio)
                    root.audio.muted = !root.muted;

            }

            ThemedTooltip {
                visible: muteButton.hovered
                text: root.muted ? "Unmute" : "Mute"
            }

        }

    }

    Behavior on color {
        ColorAnimation {
            duration: Constants.animFast
        }

    }

}
