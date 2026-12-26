import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Utils

RowLayout {
    id: root

    required property var notifData
    property var currentTime: null
    property bool showTimestamp: true
    property bool expandable: false
    property bool expanded: false
    readonly property var parsedNotif: NotificationUtils.parse(notifData)

    readonly property real headerHeight: appName.implicitHeight + Constants.size3Xs
        + Math.ceil(summaryText.implicitHeight / Math.max(1, summaryText.lineCount))

    signal toggleRequested()

    spacing: Constants.sizeSm

    NotificationIcon {
        id: iconContainer

        Layout.alignment: Qt.AlignTop | Qt.AlignLeft
        Layout.topMargin: root.showTimestamp || isUrgencyIcon ? Constants.size3Xs : 0
        readonly property real side: isUrgencyIcon ? Constants.sizeLg
            : root.showTimestamp || !summaryText.visible ? Constants.size3Xl : root.headerHeight
        Layout.preferredWidth: side
        Layout.preferredHeight: side
        notifData: root.notifData
        bgColor: Qt.alpha(Theme.bg, 0)
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        spacing: Constants.size3Xs

        RowLayout {
            Layout.fillWidth: true
            spacing: Constants.sizeXs

            ThemedText {
                id: appName

                Layout.fillWidth: true
                text: root.notifData?.appName || "Other"
                color: Theme.accent
                font.weight: Font.DemiBold
                customSize: Constants.captionSize
                elide: Text.ElideRight
            }

            ThemedText {
                Layout.alignment: Qt.AlignVCenter
                visible: root.showTimestamp
                text: {
                    if (!root.showTimestamp || !root.notifData)
                        return "";

                    let ts = root.notifData.timestamp;
                    if (!ts)
                        return "Just now";

                    return TimeUtils.timeAgo(ts, root.currentTime);
                }
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                customSize: Constants.captionSize
            }

            // Keep the full hit area without making the sender line taller.
            Item {
                id: buttonSlot

                visible: root.expandable && (bodyText.truncated || summaryText.truncated || root.expanded)
                implicitWidth: expandButton.implicitWidth
                implicitHeight: root.showTimestamp ? expandButton.implicitHeight : appName.implicitHeight

                SvgIconButton {
                    id: expandButton

                    anchors.top: parent.top
                    Accessible.name: root.expanded ? "Collapse notification" : "Expand notification"
                    padding: root.showTimestamp ? Constants.size2Xs : Constants.sizeXs
                    iconSize: root.showTimestamp ? Constants.captionSize : Constants.sizeMd
                    icon: "chevron-down"
                    iconColor: Theme.muted
                    rotation: root.expanded ? 180 : 0
                    flat: true
                    onClicked: root.toggleRequested()

                    Behavior on rotation {
                        NumberAnimation {
                            duration: Constants.animNormal
                            easing.type: Easing.OutQuint
                        }

                    }

                }
            }

        }

        ThemedText {
            id: summaryText

            Layout.fillWidth: true
            Layout.rightMargin: !root.showTimestamp && buttonSlot.visible ? buttonSlot.implicitWidth + Constants.sizeXs : 0
            text: root.parsedNotif.title
            visible: text !== "" && text !== root.notifData?.appName
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            maximumLineCount: root.expanded ? 100 : 2
            wrapMode: Text.Wrap
        }

        ThemedText {
            id: bodyText

            text: root.parsedNotif.message
            color: Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
            customSize: Constants.sizeSm
            wrapMode: Text.Wrap
            Layout.fillWidth: true
            maximumLineCount: root.expanded ? 100 : 2
            elide: Text.ElideRight
            visible: text !== ""
        }

    }

}
