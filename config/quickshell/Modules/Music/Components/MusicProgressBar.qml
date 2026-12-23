import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import qs.Core
import qs.Core.Components
import qs.Core.Services

ColumnLayout {
    id: progressRoot

    property bool isVisibleOnScreen: true
    readonly property var player: MprisService.activePlayer
    readonly property real duration: player && player.length > 0 ? player.length : 0
    readonly property real elapsed: duration > 0 ? Math.max(0, Math.min(player.position, duration)) : 0

    Layout.fillWidth: true
    spacing: Constants.size3Xs
    Layout.topMargin: Constants.size2Xs

    Timer {
        interval: MprisService.positionInterval
        running: progressRoot.visible && progressRoot.isVisibleOnScreen && MprisService.isPlaying
        triggeredOnStart: true
        repeat: true
        onTriggered: progressRoot.player?.positionChanged()
    }

    CavaConsumer {
        active: progressRoot.visible && progressRoot.isVisibleOnScreen
    }

    T.Slider {
        id: seek

        function updateProgress() {
            advance.stop();
            const delta = (position - wave.progress) * to;
            if (pressed || !progressRoot.isVisibleOnScreen || !MprisService.isPlaying || Constants.durationFactor === 0 || delta <= 0 || delta > 2 * MprisService.positionInterval / 1000) {
                wave.progress = position;
            } else {
                advance.to = position;
                advance.start();
            }
        }

        Layout.fillWidth: true
        implicitHeight: wave.implicitHeight
        enabled: progressRoot.duration > 0 && progressRoot.player.canSeek
        to: progressRoot.duration || 1
        value: progressRoot.elapsed
        wheelEnabled: false
        Accessible.name: "Playback position"
        onMoved: {
            if (enabled)
                progressRoot.player.position = value;

        }
        onPositionChanged: updateProgress()
        Component.onCompleted: wave.progress = position
        hoverEnabled: true

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }

        background: MusicCavaBars {
            id: wave

            anchors.fill: parent
            playing: progressRoot.visible && progressRoot.isVisibleOnScreen && CavaService.isCavaActive
            samples: playing ? CavaService.cavaData : []
            progress: 0

            NumberAnimation on progress {
                id: advance

                running: false
                duration: MprisService.positionInterval
                easing.type: Easing.Linear
            }

        }

        handle: Rectangle {
            visible: seek.enabled && (seek.hovered || seek.pressed)
            x: seek.position * (seek.width - width)
            width: Constants.size3Xs
            height: seek.height
            radius: width / 2
            color: Theme.fg
        }

    }

    RowLayout {
        Layout.fillWidth: true

        ThemedText {
            text: MprisService.formatTime(seek.pressed ? seek.value : progressRoot.elapsed)
            customSize: Constants.captionSize
            color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
        }

        Item {
            Layout.fillWidth: true
        }

        ThemedText {
            readonly property real remaining: Math.max(0, progressRoot.duration - (seek.pressed ? seek.value : progressRoot.elapsed))

            text: durationHover.hovered && progressRoot.duration > 0 ? "−" + MprisService.formatTime(remaining) : MprisService.formatTime(progressRoot.duration)
            customSize: Constants.captionSize
            color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)

            HoverHandler {
                id: durationHover
            }

        }

    }

}
