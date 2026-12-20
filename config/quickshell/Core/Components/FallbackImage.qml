import QtQuick

Image {
    id: root

    required property url preferred
    required property url fallback
    property bool useFallback: false

    source: useFallback ? fallback : preferred
    onPreferredChanged: useFallback = false

    Connections {
        function onStatusChanged() {
            if (root.status === Image.Error && root.fallback.toString() && root.fallback !== root.preferred)
                root.useFallback = true;

        }

        target: root
    }

}
