import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar.Components

Item {
    id: root

    property bool clickable: true
    property real artSize: Constants.sizeXl
    required property bool showMedia

    clip: true

    // Media Album Art
    Item {
        id: mediaArtBox

        width: root.artSize
        height: root.artSize
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showMedia

        Item {
            id: cover

            anchors.fill: parent
            clip: true
            visible: artImage.status === Image.Ready
            layer.enabled: true

            Image {
                id: artImage

                anchors.fill: parent
                source: MprisService.activePlayer ? (MprisService.activePlayer.trackArtUrl || "") : ""
                sourceSize: MprisService.musicCoverSourceSize
                fillMode: Image.PreserveAspectCrop
                autoTransform: true
                mipmap: true
                asynchronous: true
            }

            layer.effect: MultiEffect {
                maskEnabled: true
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1

                maskSource: ShaderEffectSource {
                    visible: false
                    hideSource: true
                    smooth: true

                    sourceItem: Rectangle {
                        width: cover.width
                        height: cover.height
                        radius: width / 2
                        antialiasing: true
                        color: Theme.white
                    }

                }

            }

        }

        SvgIcon {
            anchors.centerIn: parent
            icon: "music"
            iconSize: Constants.sizeLg
            iconColor: Theme.fg
            visible: artImage.status !== Image.Ready
            flat: true
        }

    }

    // Mini Equalizer Bars (Dynamic Island style)
    MiniCavaBars {
        id: visualizerRow

        anchors.left: mediaArtBox.right
        anchors.leftMargin: Constants.sizeXs
        anchors.verticalCenter: parent.verticalCenter
        maxBarHeight: Constants.sizeXl
        opacity: (root.showMedia && MprisService.isPlaying && root.width > 36) ? 1 : 0
        visible: opacity > 0.001

        Behavior on opacity {
            NumberAnimation {
                duration: Constants.animFast
                easing.type: Easing.OutCubic
            }

        }

    }

    // Tune SVG Icon (Control Center)
    SvgIcon {
        anchors.centerIn: parent
        icon: "tune"
        iconSize: Constants.sizeLg
        iconColor: Theme.fg
        visible: !root.showMedia
        flat: true
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        enabled: root.clickable
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton && root.showMedia && MprisService.activePlayer) {
                MprisService.activePlayer.togglePlaying();
            } else {
                if (root.showMedia)
                    AppState.toggleWidget("music");
                else
                    AppState.toggleWidget("controlCenter");
            }
        }
    }

}
