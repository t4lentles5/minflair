import QtQuick
import qs.Core
import qs.Modules.Notifications.Components

Rectangle {
    id: delegateRoot

    property var notifData
    property var notificationService
    property int itemIndex: -1
    property var currentTime
    property bool expanded: false
    property bool isDeletingAnim: false
    property bool flat: false
    readonly property real targetHeight: isDeletingAnim ? 0 : (delegateLayout.implicitHeight + Constants.panelCardPadding * 2)

    function startDeleteAnimation() {
        if (isDeletingAnim)
            return ;

        isDeletingAnim = true;
    }

    width: ListView.view ? ListView.view.width : 400
    height: targetHeight
    color: delegateRoot.flat ? Qt.alpha(Theme.bg, 0) : (delegateMouseArea.containsMouse && !delegateRoot.isDeletingAnim ? Theme.bgSecondary : Theme.bgTertiary)
    radius: delegateRoot.flat ? 0 : Constants.panelCardRadius
    border.width: flat ? 0 : Constants.hairline
    border.color: Theme.border
    z: isDeletingAnim ? 1 : 2
    clip: true
    opacity: isDeletingAnim ? 0 : 1

    Rectangle {
        id: flatHoverBackground

        visible: delegateRoot.flat
        anchors.fill: parent
        anchors.margins: Constants.size2Xs
        radius: Constants.sizeLg
        color: delegateMouseArea.containsMouse && !delegateRoot.isDeletingAnim ? Theme.bgSecondary : Qt.alpha(Theme.bg, 0)

        Behavior on color {
            ColorAnimation {
                duration: Constants.animFast
            }

        }

    }

    Item {
        id: delegateContent

        anchors.fill: parent
        x: delegateRoot.isDeletingAnim ? 36 : 0
        scale: delegateRoot.isDeletingAnim ? 0.94 : 1
        transformOrigin: Item.Center

        MouseArea {
            id: delegateMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !delegateRoot.isDeletingAnim
            onClicked: {
                if (delegateRoot.notifData && delegateRoot.notifData.openAction)
                    delegateRoot.notifData.openAction();
                else
                    delegateRoot.startDeleteAnimation();
            }
        }

        NotificationContentRow {
            id: delegateLayout

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Constants.panelCardPadding
            notifData: delegateRoot.notifData
            currentTime: delegateRoot.currentTime
            expandable: true
            expanded: delegateRoot.expanded
            enabled: !delegateRoot.isDeletingAnim
            onToggleRequested: delegateRoot.expanded = !delegateRoot.expanded
        }

        Behavior on x {
            NumberAnimation {
                duration: Constants.animFast
                easing.type: Easing.OutCubic
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: Constants.animFast
                easing.type: Easing.OutCubic
            }

        }

    }

    Behavior on color {
        ColorAnimation {
            duration: Constants.animFast
        }

    }

    Behavior on height {
        NumberAnimation {
            duration: delegateRoot.isDeletingAnim ? Math.round(180 * Constants.durationFactor) : Constants.animNormal
            easing.type: delegateRoot.isDeletingAnim ? Easing.InOutCubic : Easing.OutQuint
            onRunningChanged: {
                if (!running && delegateRoot.isDeletingAnim) {
                    if (delegateRoot.notificationService) {
                        if (delegateRoot.notifData && delegateRoot.notifData.notificationId)
                            delegateRoot.notificationService.removeNotification(delegateRoot.notifData.notificationId);
                        else if (delegateRoot.itemIndex >= 0)
                            delegateRoot.notificationService.removeHistoryItem(delegateRoot.itemIndex);
                    }
                }
            }
        }

    }

    Behavior on opacity {
        NumberAnimation {
            duration: Constants.animFast
            easing.type: Easing.OutQuad
        }

    }

}
