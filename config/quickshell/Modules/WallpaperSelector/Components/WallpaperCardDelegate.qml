import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: delegateRoot

    required property Item selectorRoot
    required property int index
    required property string name
    required property string rawPath
    // ListView preloads cards outside the clip. Only mask cards in the viewport.
    readonly property real viewportX: x + cardTranslation.x + width * (1 - scale) / 2 - (ListView.view?.contentX ?? 0)
    readonly property real distance: Math.abs(index - selectorRoot.visualIndex)
    readonly property real emphasis: Math.max(0, 1 - distance)

    width: selectorRoot.cardItemWidth
    height: selectorRoot.cardItemHeight * width / selectorRoot.selectedWidth
    z: 5 - distance
    scale: (selectorRoot.previewWidth + emphasis * (selectorRoot.selectedWidth - selectorRoot.previewWidth)) / width
    opacity: 1 - Math.min(0.52, 0.22 * distance) * (Theme.isDark ? 1 : 0.45)

    WallpaperPoster {
        id: poster

        path: delegateRoot.rawPath
    }

    Rectangle {
        id: cardBg

        anchors.fill: parent
        radius: Constants.sizeLg
        color: Theme.bgSecondary

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            opacity: delegateRoot.emphasis

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: Theme.accent
                }

                GradientStop {
                    position: 1
                    color: Theme.accentComplementary
                }

            }

        }

        Item {
            id: imageMaskContainer

            anchors.fill: parent
            anchors.margins: Constants.hairline * (1 + delegateRoot.emphasis)
            layer.enabled: delegateRoot.visible && delegateRoot.viewportX < selectorRoot.width
                && delegateRoot.viewportX + delegateRoot.width * delegateRoot.scale > 0

            Rectangle {
                anchors.fill: parent
                color: Theme.opaqueBg
            }

            Image {
                id: thumbImg

                anchors.fill: parent
                source: poster.url
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                // Use the largest card size so scrolling never requests intermediate sizes.
                sourceSize: Qt.size(Math.ceil(selectorRoot.selectedWidth), selectorRoot.cardItemHeight)
                mipmap: true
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
                        radius: Math.max(0, Constants.sizeLg - imageMaskContainer.anchors.margins)
                        antialiasing: true
                        color: Theme.white
                    }

                }

            }

        }

        SvgIcon {
            visible: poster.video || thumbImg.frameCount > 1
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Constants.sizeXs
            icon: "movie"
            iconSize: Constants.sizeMd
            bgColor: Qt.alpha(Theme.opaqueBg, Constants.secondaryIconOpacity)
            iconColor: Theme.fg
            isCircle: true
        }

        Rectangle {
            id: cardBorder

            anchors.fill: parent
            radius: Constants.sizeLg
            color: Qt.alpha(Theme.bg, 0)
            opacity: 1 - delegateRoot.emphasis
            border.width: Constants.hairline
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
        id: cardTranslation

        y: (delegateRoot.selectorRoot.cardItemHeight - delegateRoot.height) / 2
        x: delegateRoot.selectorRoot.cardOffset(delegateRoot.index)
    }

}
