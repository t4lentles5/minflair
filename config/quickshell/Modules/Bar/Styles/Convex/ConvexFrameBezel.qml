import QtQuick
import QtQuick.Shapes
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    property bool hasFrame: true
    property bool isShellReady: false
    property int barHeight: Constants.size4Xl
    property string activeBarStyle: "convex"
    property int bezelSize: DisplayProfileService.gameModeActive ? 0 : Constants.sizeXs
    property int innerRadius: Constants.size4Xl
    property real fsTransitionProg: 1
    property real expandOffset: (hasFrame && isShellReady && fsTransitionProg > 0.01) ? 0 : 28
    property real topBezelProg: 0
    // Only the side rails and bottom edge cast a shadow. Include the rounded
    // corners and a blur margin, without allocating a desktop-sized texture.
    readonly property int margin: CompositorService.shellShadowRange * 2
    readonly property int stripWidth: Math.min(Math.floor(width / 2), bezelSize + innerRadius + margin)
    readonly property int stripHeight: Math.min(height, bezelSize + margin)

    anchors.fill: parent
    anchors.topMargin: barHeight
    opacity: (hasFrame && isShellReady) ? fsTransitionProg * AppState.barSlideProgress : 0
    visible: opacity > 0.001

    Shape {
        id: frame

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: Theme.bg
            fillRule: ShapePath.OddEvenFill

            PathSvg {
                path: {
                    let W = Math.round(root.width);
                    let H = Math.round(root.height);
                    let b = root.bezelSize * root.fsTransitionProg;
                    let r = root.innerRadius;
                    let off = root.expandOffset;
                    let topBezel = (root.barHeight * root.topBezelProg) * root.fsTransitionProg;
                    let inX = b - off;
                    let inY = topBezel - off;
                    let inW = W - 2 * b + 2 * off;
                    let inH = H - topBezel - b + 2 * off;
                    if (W <= 0 || H <= 0)
                        return "";

                    let k = r * 0.552285;
                    let outer = `M 0 0 L ${W} 0 L ${W} ${H} L 0 ${H} Z `;
                    let inner = `M ${inX} ${inY + r} ` + `L ${inX} ${inY + inH - r} ` + `C ${inX} ${inY + inH - r + k}, ${inX + r - k} ${inY + inH}, ${inX + r} ${inY + inH} ` + `L ${inX + inW - r} ${inY + inH} ` + `C ${inX + inW - r + k} ${inY + inH}, ${inX + inW} ${inY + inH - r + k}, ${inX + inW} ${inY + inH - r} ` + `L ${inX + inW} ${inY + r} ` + `C ${inX + inW} ${inY + r - k}, ${inX + inW - r + k} ${inY}, ${inX + inW - r} ${inY} ` + `L ${inX + r} ${inY} ` + `C ${inX + r - k} ${inY}, ${inX} ${inY + r - k}, ${inX} ${inY + r} Z`;
                    return outer + inner;
                }
            }

        }

    }

    Repeater {
        model: root.visible && CompositorService.shadowsActive && Theme.bg.a === 1 ? 3 : 0

        delegate: Item {
            id: strip

            required property int index
            readonly property bool isBottom: index === 2

            x: isBottom ? root.stripWidth : index === 0 ? 0 : root.width - width
            y: isBottom ? root.height - height : 0
            width: isBottom ? root.width - 2 * root.stripWidth : root.stripWidth
            height: isBottom ? root.stripHeight : root.height
            clip: true

            // Overlap the blur inputs, then clip their outputs at the joins.
            ShaderEffectSource {
                id: sample

                sourceItem: frame
                sourceRect: Qt.rect(strip.x - root.margin, strip.y, strip.width + 2 * root.margin, strip.height)
                hideSource: true
                visible: false
            }

            ConvexShadow {
                source: sample
                x: -root.margin
                width: strip.width + 2 * root.margin
                height: strip.height
                autoPaddingEnabled: false
            }

        }

    }

    Behavior on expandOffset {
        enabled: AppState.barSlideProgress === 1

        NumberAnimation {
            duration: Constants.animNormal
            easing.type: Easing.OutCubic
        }

    }

    Behavior on opacity {
        enabled: AppState.barSlideProgress === 1

        NumberAnimation {
            duration: Constants.animNormal
            easing.type: (root.hasFrame) ? Easing.OutCubic : Easing.InCubic
        }

    }

}
