import QtQuick
import qs.Core.Services

Image {
    id: root

    required property string itemId
    property bool preview: false
    readonly property int pixelWidth: Math.ceil(width * Screen.devicePixelRatio)
    readonly property int pixelHeight: Math.ceil(height * Screen.devicePixelRatio)
    readonly property string requestKey: itemId + "/" + pixelWidth + "x" + pixelHeight

    function request() {
        if (visible && itemId && pixelWidth > 0 && pixelHeight > 0 && !source.toString())
            ClipboardService.requestImage(root);

    }

    onRequestKeyChanged: {
        source = "";
        Qt.callLater(request);
    }
    onVisibleChanged: Qt.callLater(request)
    Component.onCompleted: Qt.callLater(request)
    fillMode: preview ? Image.PreserveAspectFit : Image.PreserveAspectCrop
    asynchronous: true
    cache: false
    smooth: true
}
