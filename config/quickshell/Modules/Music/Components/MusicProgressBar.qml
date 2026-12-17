import QtQuick
import QtQuick.Layouts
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
    Layout.topMargin: Constants.size3Xs

    ThemedSlider {
        id: seek

        // Interpolate normal player updates, but snap when seeking or changing tracks.
        property real previous: 0
        property bool jumped: true

        variant: ThemedSlider.Compact
        showValue: false
        acceptWheel: false
        interactive: progressRoot.duration > 0 && progressRoot.player.canSeek
        from: 0
        to: Math.max(1, progressRoot.duration)
        stepSize: 0
        value: progressRoot.elapsed
        motionEasing: Easing.Linear
        motionDuration: Constants.durationFactor > 0 && progressRoot.isVisibleOnScreen && MprisService.isPlaying && !jumped ? MprisService.positionInterval : 0
        onValueChanged: {
            jumped = value < previous || value - previous > MprisService.positionInterval / 1000 * 2;
            previous = value;
        }
        onMoved: (seconds) => {
            if (interactive)
                progressRoot.player.position = seconds;

        }
    }

    RowLayout {
        Layout.fillWidth: true

        ThemedText {
            text: MprisService.formatTime(seek.pressed ? seek.liveValue : progressRoot.elapsed)
            customSize: Constants.sizeXs
            color: Theme.muted
        }

        Item {
            Layout.fillWidth: true
        }

        ThemedText {
            text: MprisService.formatTime(progressRoot.duration)
            customSize: Constants.sizeXs
            color: Theme.muted
        }

    }

}
