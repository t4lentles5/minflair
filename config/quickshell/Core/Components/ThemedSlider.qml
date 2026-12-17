import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    enum Variant {
        Default,
        Circular,
        Compact
    }

    property string label: ""
    property string icon: ""
    property string iconTooltip: ""
    property string suffix: "%"
    property int decimals: 0
    property color accentColor: Theme.accent
    property color endColor: accentColor
    property color iconBackground: enabled && !isMuted ? Theme.bgAccent : Theme.bgSecondary
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property real value: 0
    property bool enabled: true
    property bool isMuted: false
    property bool showValue: true
    property int variant: ThemedSlider.Default
    property bool interactive: true
    property bool acceptWheel: true
    property int motionDuration: Constants.animFast
    property int motionEasing: Easing.OutCubic
    readonly property bool circular: variant === ThemedSlider.Circular
    readonly property int rowHeight: circular ? Constants.size3Xl : variant === ThemedSlider.Compact ? Constants.sizeLg : Constants.size2Xl + Constants.size3Xs
    readonly property bool pressed: internalSlider.pressed
    readonly property real liveValue: internalSlider.value
    readonly property bool showHeaderValue: label !== "" && icon === ""
    readonly property string valueText: (decimals > 0 ? value.toFixed(decimals) : Math.round(value)) + suffix

    signal moved(real val)
    signal iconClicked()

    Layout.fillWidth: true
    implicitHeight: root.label !== "" ? (labelRow.implicitHeight + mainRow.implicitHeight + Constants.size2Xs) : root.rowHeight

    ColumnLayout {
        anchors.fill: parent
        spacing: Constants.size2Xs

        RowLayout {
            id: labelRow

            Layout.fillWidth: true
            visible: root.label !== ""

            ThemedText {
                text: root.label
                font.bold: true
                color: Theme.fg
                Layout.fillWidth: true
            }

            ThemedText {
                text: root.valueText
                font.bold: true
                color: Theme.muted
                visible: root.showValue && root.showHeaderValue
            }

        }

        RowLayout {
            id: mainRow

            Layout.fillWidth: true
            Layout.preferredHeight: root.rowHeight
            spacing: Constants.sizeSm

            // Left Icon
            SvgIcon {
                id: sliderIcon

                icon: root.icon
                iconSize: root.circular ? Constants.sizeLg : Constants.sizeLg + Constants.size3Xs
                flat: !root.circular
                isCircle: root.circular
                Layout.preferredWidth: root.circular ? root.rowHeight : implicitWidth
                Layout.preferredHeight: root.circular ? root.rowHeight : implicitHeight
                iconColor: (root.enabled && !root.isMuted) ? Theme.fg : Theme.muted
                bgColor: root.circular ? root.iconBackground : Qt.alpha(Theme.bg, 0)
                visible: root.icon !== ""
                Layout.alignment: Qt.AlignVCenter

                ThemedTooltip {
                    text: root.iconTooltip
                    visible: text !== "" && iconMouse.containsMouse
                }

                MouseArea {
                    id: iconMouse

                    anchors.fill: parent
                    hoverEnabled: root.iconTooltip !== ""
                    cursorShape: parent.visible ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.iconClicked()
                }

                Behavior on iconColor {
                    ColorAnimation {
                        duration: Constants.animFast
                    }

                }

            }

            // Center Slider
            Slider {
                id: internalSlider

                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: root.rowHeight
                from: root.from
                to: root.to
                stepSize: root.stepSize
                value: root.value
                enabled: root.interactive && root.enabled && !root.isMuted
                leftPadding: 0
                rightPadding: 0
                topPadding: 0
                bottomPadding: 0
                onMoved: {
                    root.moved(internalSlider.value);
                }

                HoverHandler {
                    id: sliderHover

                    cursorShape: internalSlider.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                }

                WheelHandler {
                    enabled: root.acceptWheel && internalSlider.enabled
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: (event) => {
                        let step = (root.to - root.from) / Constants.sliderWheelSteps;
                        if (root.stepSize > 0 && root.stepSize > step)
                            step = root.stepSize;

                        let delta = event.angleDelta.y > 0 ? step : -step;
                        let newVal = Math.max(root.from, Math.min(root.to, root.value + delta));
                        if (newVal !== root.value)
                            root.moved(newVal);

                    }
                }

                background: SliderTrack {
                    id: track

                    x: internalSlider.leftPadding
                    y: Math.round(internalSlider.topPadding + (internalSlider.availableHeight - height) / 2)
                    width: internalSlider.availableWidth
                    height: root.variant === ThemedSlider.Compact ? Constants.size2Xs : Constants.sizeXs
                    position: internalSlider.position
                    fillColor: root.enabled && !root.isMuted ? root.accentColor : Theme.muted
                    endColor: root.enabled && !root.isMuted ? root.endColor : Theme.muted
                    motionDuration: internalSlider.pressed ? 0 : root.motionDuration
                    motionEasing: root.motionEasing

                    transform: Scale {
                        origin.x: track.width / 2
                        xScale: internalSlider.mirrored ? -1 : 1
                    }

                }

                handle: Rectangle {
                    readonly property real fraction: internalSlider.mirrored ? 1 - track.displayPosition : track.displayPosition

                    x: internalSlider.leftPadding + fraction * (internalSlider.availableWidth - width)
                    y: Math.round(internalSlider.topPadding + (internalSlider.availableHeight - height) / 2)
                    width: root.variant === ThemedSlider.Compact ? Constants.sizeSm : Constants.sizeMd
                    height: width
                    opacity: internalSlider.enabled && (internalSlider.pressed || sliderHover.hovered) ? 1 : 0
                    radius: height / 2
                    color: track.endColor
                    scale: internalSlider.pressed ? Constants.sliderHandlePressedScale : (sliderHover.hovered ? Constants.sliderHandleHoverScale : 1)
                    transformOrigin: Item.Center

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Constants.animFast
                        }

                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Constants.animFast
                        }

                    }

                    Behavior on scale {
                        NumberAnimation {
                            duration: Constants.animFast
                            easing.type: Easing.OutBack
                        }

                    }

                }

            }

            // Right Value
            ThemedText {
                id: valueLabel

                text: root.valueText
                font.bold: true
                color: (root.enabled && !root.isMuted) ? Theme.fg : Theme.muted
                visible: root.showValue && !root.showHeaderValue
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: Constants.sliderValueWidth
                horizontalAlignment: Text.AlignRight
            }

        }

    }

}
