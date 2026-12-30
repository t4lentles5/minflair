import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Popup {
    id: root

    property Component frameOverlay
    property string title
    property url imageSource
    property real aspectRatio: 1
    property bool circular: false
    property real offsetX: 0.5
    property real offsetY: 0.5
    property real zoom: 1

    signal applied(var crop)

    function edit(uri, crop) {
        imageSource = uri;
        offsetX = crop.x ?? 0.5;
        offsetY = crop.y ?? 0.5;
        zoom = crop.zoom ?? 1;
        open();
    }

    function pan(dx, dy) {
        if (picture.overflowX > 0.5)
            offsetX = Math.max(0, Math.min(1, offsetX - dx / picture.overflowX));

        if (picture.overflowY > 0.5)
            offsetY = Math.max(0, Math.min(1, offsetY - dy / picture.overflowY));

    }

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(Constants.cropEditorWidth, parent.width - Constants.size2Xl)
    padding: Constants.sizeLg
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape
    onClosed: imageSource = ""

    Overlay.modal: Rectangle {
        color: Qt.alpha(Theme.opaqueBg, Constants.secondaryTextOpacity)
    }

    background: Rectangle {
        radius: Constants.panelCardRadius
        color: Theme.opaqueBg
        border.width: Constants.hairline
        border.color: Theme.border
    }

    contentItem: ColumnLayout {
        spacing: Constants.sizeSm

        ThemedText {
            text: root.title
            font.bold: true
            customSize: Constants.sizeLg
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(Constants.cropEditorWidth / 2, root.parent.height * 0.42)
            color: Theme.bgSecondary
            clip: true

            PositionedImage {
                id: picture

                x: mask.frame.x
                y: mask.frame.y
                width: mask.frame.width
                height: mask.frame.height
                preferred: root.imageSource
                sourceSize.width: Math.ceil(Constants.cropEditorWidth * zoomControl.to / 100)
                positionX: root.offsetX
                positionY: root.offsetY
                zoom: root.zoom
                clip: false
            }

            ImageCropFrame {
                id: mask

                anchors.fill: parent
                inset: Constants.sizeLg
                aspectRatio: root.aspectRatio
                circular: root.circular
            }

            Loader {
                x: mask.frame.x
                y: mask.frame.y
                width: mask.frame.width
                height: mask.frame.height
                enabled: false
                sourceComponent: root.frameOverlay
            }

            MouseArea {
                property point previous

                anchors.fill: parent
                preventStealing: true
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onPressed: (mouse) => {
                    return previous = Qt.point(mouse.x, mouse.y);
                }
                onPositionChanged: (mouse) => {
                    if (pressed) {
                        root.pan(mouse.x - previous.x, mouse.y - previous.y);
                        previous = Qt.point(mouse.x, mouse.y);
                    }
                }
            }

        }

        ThemedText {
            Layout.alignment: Qt.AlignHCenter
            color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
            text: picture.status === Image.Error ? "Unable to load image" : "Drag the image to reposition"
        }

        Flow {
            Layout.fillWidth: true
            Layout.preferredHeight: childrenRect.height
            spacing: Constants.sizeXs

            ThemedSegmented {
                visible: picture.overflowX > 0.5
                model: [{
                    "label": "Left",
                    "value": 0
                }, {
                    "label": "Center",
                    "value": 0.5
                }, {
                    "label": "Right",
                    "value": 1
                }]
                currentValue: root.offsetX
                onActivated: (value) => {
                    return root.offsetX = value;
                }
            }

            ThemedSegmented {
                visible: picture.overflowY > 0.5
                model: [{
                    "label": "Top",
                    "value": 0
                }, {
                    "label": "Middle",
                    "value": 0.5
                }, {
                    "label": "Bottom",
                    "value": 1
                }]
                currentValue: root.offsetY
                onActivated: (value) => {
                    return root.offsetY = value;
                }
            }

        }

        ThemedSlider {
            id: zoomControl

            label: "Zoom"
            from: 100
            to: 400
            value: root.zoom * 100
            onMoved: (val) => {
                return root.zoom = val / 100;
            }
        }

        RowLayout {
            spacing: Constants.sizeXs

            ThemedButton {
                text: "Reset"
                onClicked: {
                    root.offsetX = 0.5;
                    root.offsetY = 0.5;
                    root.zoom = 1;
                }
            }

            Item {
                Layout.fillWidth: true
            }

            ThemedButton {
                text: "Cancel"
                onClicked: root.close()
            }

            ThemedButton {
                text: "Apply"
                primary: true
                disabled: picture.status !== Image.Ready
                onClicked: {
                    root.applied({
                        "x": root.offsetX,
                        "y": root.offsetY,
                        "zoom": root.zoom
                    });
                    root.close();
                }
            }

        }

    }

}
