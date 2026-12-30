import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Modules.Bar

Rectangle {
    id: root

    property bool expanded: true
    property int maximumWidth: BarStyleConfig.barTrayWidth
    readonly property bool available: tray.shouldShow
    property real trayWidth: expanded ? tray.implicitWidth : 0

    implicitWidth: available ? trayWidth + toggle.width + Constants.size2Xs : 0
    implicitHeight: Constants.barIndicatorHeight
    color: Theme.bgSecondary
    radius: height / 2
    visible: available
    clip: true

    Item {
        x: Constants.size2Xs
        width: root.trayWidth
        height: parent.height
        clip: true

        SystemTrayGroup {
            id: tray

            anchors.verticalCenter: parent.verticalCenter
            compact: true
            hasBackground: false
            sideMargin: 0
            itemSize: Constants.sizeXl
            iconSize: Constants.sizeSm
            itemSpacing: Constants.size2Xs
            maxWidth: root.maximumWidth
            enabled: root.expanded
        }

    }

    MouseArea {
        id: toggle

        anchors.right: parent.right
        width: Constants.sizeXl
        height: parent.height
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded

        SvgIcon {
            anchors.centerIn: parent
            icon: "chevron-right"
            flat: true
            iconSize: Constants.sizeSm
            iconColor: toggle.containsMouse ? Theme.accent : Theme.fg
            rotation: root.expanded ? 0 : 180

            Behavior on rotation {
                NumberAnimation {
                    duration: Constants.animFast
                }

            }

        }

    }

    Behavior on trayWidth {
        NumberAnimation {
            duration: Constants.animNormal
            easing.type: Easing.OutCubic
        }

    }

}
