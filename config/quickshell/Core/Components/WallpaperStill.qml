import QtQuick
import qs.Core
import qs.Core.Services

Item {
    id: root

    property int resolution: Constants.cropEditorWidth
    readonly property bool cropMode: WallpaperManager.resizeMode === "crop"
    readonly property var crop: WallpaperManager.cropFor(WallpaperManager.currentWallpaperPath)
    readonly property int status: cropMode ? cropped.status : scaled.status

    PositionedImage {
        id: cropped

        stillOnly: true
        anchors.fill: parent
        preferred: root.cropMode ? WallpaperManager.previewUrl : ""
        crop: root.crop
        sourceSize.width: root.resolution
    }

    Image {
        id: scaled

        anchors.fill: parent
        source: root.cropMode ? "" : WallpaperManager.previewUrl
        fillMode: WallpaperManager.resizeMode === "fit" ? Image.PreserveAspectFit : Image.Stretch
        sourceSize.width: root.resolution
        autoTransform: true
        asynchronous: true
    }

}
