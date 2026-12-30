import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Modules.Bar
import qs.Core.Components
import qs.Core.Services

RowLayout {
    id: root

    readonly property string appId: ToplevelManager.activeToplevel?.appId ?? ""
    readonly property string shellTitle: appId === "org.quickshell" ? (ToplevelManager.activeToplevel?.title ?? "") : ""
    readonly property var entry: appId ? DesktopEntries.heuristicLookup(appId) : null
    visible: SettingsService.barShowApp
    spacing: Constants.size2Xs

    Rectangle {
        implicitHeight: Constants.barIndicatorHeight
        implicitWidth: implicitHeight
        radius: height / 2
        color: Theme.bgSecondary

        SvgIcon {
            anchors.centerIn: parent
            flat: true
            icon: root.appId ? "window" : "monitor"
            iconSize: Constants.sizeMd
            iconColor: Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
        }
    }

    ThemedText {
        text: root.shellTitle || root.entry?.name || root.appId.split(".").pop() || "Desktop"
        font.weight: Font.DemiBold
        Layout.maximumWidth: root.shellTitle ? 2 * BarStyleConfig.barAppMaxWidth : BarStyleConfig.barAppMaxWidth
        elide: Text.ElideRight
    }
}
