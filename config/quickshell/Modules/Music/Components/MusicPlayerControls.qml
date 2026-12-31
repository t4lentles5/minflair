import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Core
import qs.Core.Components
import qs.Core.Services

RowLayout {
    id: playerControls

    property real rasterScale: 1
    property int currentLoopState: 0
    property bool isShuffleActive: false

    Layout.fillWidth: true
    Layout.topMargin: 0
    spacing: 0

    SvgIconButton {
        icon: "player-shuffle"
        rasterScale: playerControls.rasterScale
        iconSize: Constants.sizeMd
        flat: true
        iconColor: playerControls.isShuffleActive ? Theme.accent : (MprisService.activePlayer !== null ? Theme.fg : Theme.muted)
        disabled: MprisService.activePlayer === null
        onClicked: {
            MprisService.toggleShuffle();
        }
    }

    Item {
        Layout.fillWidth: true
    }

    SvgIconButton {
        icon: "player-previous"
        rasterScale: playerControls.rasterScale
        iconSize: Constants.sizeLg
        flat: true
        iconColor: MprisService.activePlayer !== null ? Theme.fg : Theme.muted
        disabled: MprisService.activePlayer === null
        onClicked: {
            if (MprisService.activePlayer)
                MprisService.activePlayer.previous();

        }
    }

    Item {
        Layout.fillWidth: true
    }

    // PROMINENT PLAY/PAUSE
    Rectangle {
        width: Constants.size4Xl
        height: width
        radius: width / 2
        color: Qt.alpha(Theme.bg, 0)
        scale: playHover.pressed ? Constants.controlPressedScale : playHover.containsMouse ? Constants.controlHoverScale : 1

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            rotation: -45
            antialiasing: true

            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Theme.accent
                }

                GradientStop {
                    position: 1
                    color: Theme.accentComplementary
                }

            }

        }

        SvgIcon {
            anchors.centerIn: parent
            icon: MprisService.isPlaying ? "player-pause" : "player-play"
            rasterScale: playerControls.rasterScale
            iconSize: Constants.sizeXl
            iconColor: Theme.bg
            flat: true
        }

        MouseArea {
            id: playHover

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: (mouse) => {
                if (MprisService.activePlayer !== null) {
                    if (mouse.button === Qt.LeftButton)
                        MprisService.activePlayer.togglePlaying();
                    else if (mouse.button === Qt.RightButton)
                        MprisService.killConfiguredPlayer();
                } else {
                    MprisService.launchPlayer();
                }
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Constants.animFast
            }

        }

    }

    Item {
        Layout.fillWidth: true
    }

    SvgIconButton {
        icon: "player-next"
        rasterScale: playerControls.rasterScale
        iconSize: Constants.sizeLg
        flat: true
        iconColor: MprisService.activePlayer !== null ? Theme.fg : Theme.muted
        disabled: MprisService.activePlayer === null
        onClicked: {
            if (MprisService.activePlayer)
                MprisService.activePlayer.next();

        }
    }

    Item {
        Layout.fillWidth: true
    }

    SvgIconButton {
        icon: playerControls.currentLoopState === 1 ? "player-loop-once" : "player-loop"
        rasterScale: playerControls.rasterScale
        iconSize: Constants.sizeMd
        flat: true
        iconColor: (playerControls.currentLoopState !== 0) ? Theme.accent : (MprisService.activePlayer !== null ? Theme.fg : Theme.muted)
        disabled: MprisService.activePlayer === null
        onClicked: {
            MprisService.cycleLoop();
        }
    }

}
