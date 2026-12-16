import QtQuick
import QtQuick.Effects
import qs.Core

Item {
    id: delegateRoot

    required property Item selectorRoot
    required property ListView targetView
    required property int index
    required property string name
    required property string filePath
    required property string rawPath
    readonly property real distance: Math.abs(index - targetView.currentIndex)

    width: selectorRoot.cardItemWidth
    height: selectorRoot.cardItemHeight * width / selectorRoot.selectedWidth
    z: 5 - distance
    scale: (distance === 0 ? selectorRoot.selectedWidth : selectorRoot.previewWidth) / width
    opacity: Math.max(0.48, 1 - 0.22 * distance)

    Rectangle {
        id: cardBg

        anchors.fill: parent
        radius: Constants.sizeLg
        color: Theme.bgSecondary

        Item {
            id: imageMaskContainer

            anchors.fill: parent
            anchors.margins: cardBorder.border.width
            layer.enabled: true

            Image {
                id: thumbImg

                anchors.fill: parent
                source: delegateRoot.filePath
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                sourceSize: Qt.size(450, 270)
                mipmap: true
                opacity: status === Image.Ready ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Constants.animNormal
                        easing.type: Easing.OutCubic
                    }

                }

            }

            layer.effect: MultiEffect {
                maskEnabled: true
                // Keep a real 0..1 alpha ramp so the antialiased rounded
                // corners are not promoted to fully opaque.
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1

                maskSource: ShaderEffectSource {
                    visible: false
                    hideSource: true
                    smooth: true

                    sourceItem: Rectangle {
                        width: imageMaskContainer.width
                        height: imageMaskContainer.height
                        radius: Math.max(0, Constants.sizeLg - cardBorder.border.width)
                        antialiasing: true
                        color: Theme.white
                    }

                }

            }

        }

        Rectangle {
            id: cardBorder

            anchors.fill: parent
            radius: Constants.sizeLg
            color: "transparent"
            border.width: 1
            border.color: hoverHandler.hovered ? Theme.fg : Theme.border
        }

    }

    HoverHandler {
        id: hoverHandler

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: delegateRoot.selectorRoot.setWallpaper(delegateRoot.rawPath)
    }

    transform: Translate {
        y: (delegateRoot.selectorRoot.cardItemHeight - delegateRoot.height) / 2
        x: delegateRoot.selectorRoot.cardOffset(delegateRoot.index, delegateRoot.targetView.currentIndex, delegateRoot.targetView.count)

        Behavior on x {
            NumberAnimation {
                duration: delegateRoot.selectorRoot.motionDuration
                easing.type: Easing.OutCubic
            }

        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: delegateRoot.selectorRoot.motionDuration
            easing.type: Easing.OutCubic
        }

    }

    Behavior on opacity {
        NumberAnimation {
            duration: delegateRoot.selectorRoot.motionDuration
            easing.type: Easing.OutCubic
        }

    }

}
