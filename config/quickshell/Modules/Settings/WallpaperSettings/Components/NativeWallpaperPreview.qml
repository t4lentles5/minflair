import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

ColumnLayout {
    id: root

    readonly property real ratio: Screen.width > 0 && Screen.height > 0 ? Screen.width / Screen.height : 1
    readonly property string path: WallpaperManager.currentWallpaperPath

    Layout.fillWidth: true
    spacing: Constants.sizeSm

    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: Math.min(root.width, (Constants.cropEditorWidth / 2) * root.ratio)
        Layout.preferredHeight: width / root.ratio
        color: Theme.black
        clip: true

        WallpaperStill {
            id: preview

            anchors.fill: parent
            resolution: Constants.cropEditorWidth * 2
        }

        ThemedText {
            anchors.centerIn: parent
            visible: !WallpaperManager.previewUrl
            color: Theme.white
            text: root.path ? "Preview unavailable" : "Choose a wallpaper"
        }

    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        visible: preview.cropMode
        spacing: Constants.sizeXs

        ThemedButton {
            text: "Adjust position…"
            disabled: preview.status !== Image.Ready
            onClicked: {
                editor.targetPath = root.path;
                editor.edit(WallpaperManager.previewUrl, preview.crop);
            }
        }

        ThemedButton {
            text: "Reset position"
            disabled: !root.path
            onClicked: WallpaperManager.saveCrop(root.path, {
                "x": 0.5,
                "y": 0.5,
                "zoom": 1
            })
        }

    }

    ImageCropEditor {
        id: editor

        property string targetPath

        title: "Adjust wallpaper"
        aspectRatio: root.ratio
        onApplied: (crop) => {
            return WallpaperManager.saveCrop(targetPath, crop);
        }
    }

}
