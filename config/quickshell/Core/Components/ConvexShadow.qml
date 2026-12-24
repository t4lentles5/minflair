import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Core.Services

MultiEffect {
    shadowEnabled: true
    shadowColor: Qt.alpha(Theme.shadow, Theme.isDark ? 1 : Math.min(1, Theme.shadow.a * 1.6))
    blurMax: CompositorService.shellShadowRange
    shadowBlur: 1
    shadowVerticalOffset: 0
    shadowHorizontalOffset: 0
}
