import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar.Components

Item {
    id: root

    required property var notificationService
    readonly property alias popup: popup

    Rectangle {
        id: popup

        width: notifications.notifW
        height: notifications.notifH
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Constants.sizeLg
        x: root.width - (width + Constants.sizeLg) * notifications.notifProgress
        visible: notifications.visible
        color: Theme.bg
        radius: Constants.panelCardRadius

        BaseNotifLayer {
            id: notifications

            anchors.fill: parent
            notificationService: root.notificationService
            lockScope: "edge"
            notifProgress: hasActiveNotifications && !isRemovingNotif ? 1 : 0

            Behavior on notifProgress {
                NumberAnimation {
                    duration: Constants.animFast
                    easing.type: Easing.OutCubic
                    onRunningChanged: {
                        if (!running && notifications.isRemovingNotif) {
                            notifications.isRemovingNotif = false;
                            notifications.dismissActiveNotifications();
                        }
                    }
                }

            }

        }

    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Constants.sizeLg
        height: Constants.size4Xl
        width: row.implicitWidth + Constants.size3Xl
        radius: height / 2
        color: Theme.bg
        opacity: OsdService.isOpen ? 1 : 0
        visible: opacity > 0

        RowLayout {
            id: row

            anchors.centerIn: parent
            spacing: Constants.sizeSm

            SvgIcon {
                icon: OsdService.icon
                iconSize: Constants.sizeLg
                iconColor: OsdService.isMuted ? Theme.muted : Theme.accent
                flat: true
            }

            SliderTrack {
                visible: OsdService.showProgress
                Layout.preferredWidth: PanelMetrics.quickTileWidth
                position: OsdService.level
                fillColor: OsdService.isMuted ? Theme.muted : Theme.accent
            }

            ThemedText {
                visible: !OsdService.showProgress
                text: OsdService.title
            }

            ThemedText {
                text: OsdService.valueText
                font.weight: Font.DemiBold
            }

        }

        Behavior on opacity {
            NumberAnimation {
                duration: Constants.animFast
            }

        }

    }

}
