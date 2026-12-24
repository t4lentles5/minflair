import QtQuick

Item {
    id: root

    required property url preferred
    property url fallback
    property url posterSource
    property var crop: ({
    })
    property real positionX: Math.max(0, Math.min(1, crop.x ?? 0.5))
    property real positionY: Math.max(0, Math.min(1, crop.y ?? 0.5))
    property real zoom: Math.max(1, Math.min(4, crop.zoom ?? 1))
    property bool playbackActive: visible
    property bool stillOnly: false
    property bool keepPlaybackLoaded: onScreen
    readonly property bool onScreen: playbackActive && !!Window.window?.visible
    readonly property bool movie: isMovie(preferred)
    readonly property bool failed: playback.status === Loader.Error || !!playback.item?.failed
    readonly property int status: failed && !fallback.toString() ? Image.Error
        : !movie || failed ? picture.status
        : playback.item?.ready || picture.status === Image.Ready ? Image.Ready : Image.Loading
    property alias sourceSize: picture.sourceSize
    readonly property real ratio: playback.item?.ratio || picture.implicitWidth / Math.max(1, picture.implicitHeight) || 1
    readonly property real overflowX: Math.max(0, picture.width - width)
    readonly property real overflowY: Math.max(0, picture.height - height)

    function isMovie(uri) {
        return !stillOnly && /\.(gif|mp4|webm)$/i.test(uri.toString().split("#")[0]);
    }

    clip: true

    Item {
        width: Math.max(root.width, root.height * root.ratio) * root.zoom
        height: width / root.ratio
        x: -root.overflowX * root.positionX
        y: -root.overflowY * root.positionY

        Loader {
            id: playback

            anchors.fill: parent
            // Reload even when only the saved file's revision changed.
            property url selection: root.movie && root.keepPlaybackLoaded ? root.preferred : ""
            onSelectionChanged: {
                source = "";
                const path = selection.toString().split("#")[0];
                if (root.isMovie(path)) {
                    setSource("LoopingVideo.qml", {
                        fileUrl: path,
                        suspended: Qt.binding(() => !root.onScreen)
                    });
                }
            }
        }

        FallbackImage {
            id: picture

            anchors.fill: parent
            visible: !root.movie || root.failed || !playback.item?.ready
            preferred: root.movie ? (root.failed ? root.fallback : root.posterSource) : root.preferred
            fallback: root.fallback
            fillMode: Image.Stretch
            asynchronous: true
            autoTransform: true
            mipmap: true
            // Saved profile images and posters carry a revision in the URL.
            // Unversioned files can change in place.
            cache: /#\d+$/.test(source.toString())
        }
    }

}
