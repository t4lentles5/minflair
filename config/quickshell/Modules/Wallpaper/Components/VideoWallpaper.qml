import QtMultimedia
import QtQuick

VideoOutput {
    id: output

    required property url fileUrl
    required property bool suspended
    readonly property bool ready: sourceRect.width > 0 && sourceRect.height > 0
    readonly property bool failed: player.error !== MediaPlayer.NoError || (player.mediaStatus === MediaPlayer.LoadedMedia && !player.hasVideo)
    readonly property real ratio: sourceRect.width / Math.max(1, sourceRect.height)
    // Even a paused wallpaper needs to deliver its first frame.
    readonly property bool freeze: ready && suspended

    fillMode: VideoOutput.Stretch
    onFreezeChanged: {
        if (freeze)
            player.pause();
        else if (ready)
            player.play();
    }

    // No AudioOutput: a wallpaper must never play audio.
    MediaPlayer {
        id: player

        source: output.fileUrl
        videoOutput: output
        loops: MediaPlayer.Infinite
        autoPlay: true
    }

}
