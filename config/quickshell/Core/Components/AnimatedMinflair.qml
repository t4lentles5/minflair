import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.Core
import qs.Core.Services

Item {
    id: root

    property int iconSize: Constants.size3Xl
    property color iconColor: Theme.accent
    property string plusStarPath: "M 11.6 2.5 Q 12 1.2 12.4 2.5 L 14 10 L 21.5 11.6 Q 22.8 12 21.5 12.4 L 14 14 L 12.4 21.5 Q 12 22.8 11.6 21.5 L 10 14 L 2.5 12.4 Q 1.2 12 2.5 11.6 L 10 10 Z"
    property real fontScale: SettingsService.fontScale
    property bool animationsEnabled: CompositorService.shellAnimationsEnabled
    property real durationFactor: Constants.durationFactor
    property bool shadowEnabled: CompositorService.shellShadow && !DisplayProfileService.gameModeActive && (SystemInfoService.powerProfile !== "power-saver")
    property bool enableIntroAnim: true
    property bool enableIntervalAnim: true
    readonly property int scaledIconSize: Math.round(iconSize * fontScale)
    readonly property int artworkSize: 24

    width: scaledIconSize
    height: scaledIconSize
    implicitWidth: scaledIconSize
    implicitHeight: scaledIconSize
    layer.enabled: shadowEnabled

    Item {
        id: starContainer

        width: root.artworkSize
        height: width
        scale: root.scaledIconSize / root.artworkSize
        rotation: 45
        anchors.centerIn: parent
        enabled: false

        Item {
            id: mainStarShape

            anchors.fill: parent
            transformOrigin: Item.Center
            rotation: 0

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                opacity: 0.4

                ShapePath {
                    fillColor: root.iconColor
                    strokeColor: "transparent"
                    strokeWidth: 0

                    PathSvg {
                        path: root.plusStarPath
                    }

                }

            }

        }

        Item {
            id: xStarShape

            anchors.fill: parent
            transformOrigin: Item.Center
            rotation: 45
            scale: 1

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                opacity: 1

                ShapePath {
                    fillColor: root.iconColor
                    strokeColor: "transparent"
                    strokeWidth: 0

                    PathSvg {
                        path: root.plusStarPath
                    }

                }

            }

        }

        SequentialAnimation {
            id: introAnim

            running: root.animationsEnabled && root.enableIntroAnim

            PropertyAction {
                target: mainStarShape
                property: "scale"
                value: 0
            }

            PropertyAction {
                target: xStarShape
                property: "scale"
                value: 0
            }

            PropertyAction {
                target: mainStarShape
                property: "rotation"
                value: -360
            }

            PropertyAction {
                target: xStarShape
                property: "rotation"
                value: -315
            }

            PauseAnimation {
                duration: Math.round(200 * root.durationFactor)
            }

            ParallelAnimation {
                ParallelAnimation {
                    NumberAnimation {
                        target: mainStarShape
                        property: "scale"
                        to: 1
                        duration: Math.round(900 * root.durationFactor)
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.2
                    }

                    NumberAnimation {
                        target: mainStarShape
                        property: "rotation"
                        to: 0
                        duration: Math.round(900 * root.durationFactor)
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.2
                    }

                }

                SequentialAnimation {
                    PauseAnimation {
                        duration: Math.round(150 * root.durationFactor)
                    }

                    ParallelAnimation {
                        NumberAnimation {
                            target: xStarShape
                            property: "scale"
                            to: 1
                            duration: Math.round(900 * root.durationFactor)
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.2
                        }

                        NumberAnimation {
                            target: xStarShape
                            property: "rotation"
                            to: 45
                            duration: Math.round(900 * root.durationFactor)
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.2
                        }

                    }

                }

            }

        }

        SequentialAnimation {
            id: intervalAnim

            running: root.animationsEnabled && root.durationFactor > 0 && root.enableIntervalAnim && !introAnim.running
            loops: Animation.Infinite

            PauseAnimation {
                duration: Math.round(500 * root.durationFactor) * 10
            }

            ParallelAnimation {
                NumberAnimation {
                    target: mainStarShape
                    property: "rotation"
                    from: 0
                    to: 90
                    duration: Math.round(400 * root.durationFactor) * 3
                    easing.type: Easing.InOutBack
                    easing.overshoot: 1.2
                }

                NumberAnimation {
                    target: xStarShape
                    property: "rotation"
                    from: 45
                    to: -45
                    duration: Math.round(400 * root.durationFactor) * 3
                    easing.type: Easing.InOutBack
                    easing.overshoot: 1.2
                }

            }

            PropertyAction {
                target: mainStarShape
                property: "rotation"
                value: 0
            }

            PropertyAction {
                target: xStarShape
                property: "rotation"
                value: 45
            }

        }

    }

    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: root.iconColor
        blurMax: 16
        shadowBlur: 1
        shadowVerticalOffset: 0
        shadowHorizontalOffset: 0
    }

}
