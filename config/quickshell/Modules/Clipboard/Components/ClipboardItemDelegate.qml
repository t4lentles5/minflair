import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Item {
    id: delegateRoot

    property string itemText: ""
    property string itemId: ""
    property string itemFullLine: ""
    property bool isImg: false
    property bool isCurrent: false
    property bool isDeletingAnim: false
    readonly property string normalizedText: itemText.trim()
    readonly property bool isColor: /^#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(normalizedText)
    readonly property bool isUrl: /^https?:\/\//i.test(normalizedText)
    readonly property string urlHost: {
        if (!isUrl)
            return "";

        let match = normalizedText.match(/^https?:\/\/([^/?#]+)/i);
        return match ? match[1] : normalizedText;
    }
    readonly property string urlPath: {
        if (!isUrl)
            return "";

        let match = normalizedText.match(/^https?:\/\/[^/?#]+([^#]*)/i);
        return match && match[1] ? match[1] : "/";
    }
    readonly property real baseHeight: isImg ? 56 : 44

    signal copyRequested(string itemId)
    signal deleteRequested(string fullLine)

    function startDeleteAnimation() {
        if (isDeletingAnim)
            return ;

        isDeletingAnim = true;
    }

    width: ListView.view ? ListView.view.width : 400
    height: isDeletingAnim ? 0 : baseHeight
    z: isDeletingAnim ? 1 : 2
    clip: true
    opacity: isDeletingAnim ? 0 : 1

    Item {
        id: delegateContent

        anchors.fill: parent
        x: delegateRoot.isDeletingAnim ? 36 : 0
        scale: delegateRoot.isDeletingAnim ? 0.94 : 1
        transformOrigin: Item.Center

        Rectangle {
            anchors.fill: parent
            radius: Constants.sizeLg
            color: Theme.bgSecondary
            border.width: 1
            border.color: Theme.border
            visible: hoverHandler.hovered && !delegateRoot.isCurrent && !delegateRoot.isDeletingAnim
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Constants.sizeSm
            anchors.rightMargin: Constants.sizeXs
            spacing: Constants.sizeSm

            Rectangle {
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                radius: Constants.size2Xs
                color: delegateRoot.isColor ? delegateRoot.normalizedText : "transparent"
                border.width: delegateRoot.isColor ? 1 : 0
                border.color: Theme.border
                visible: delegateRoot.isColor
            }

            SvgIcon {
                icon: delegateRoot.isUrl ? "search" : "clipboard"
                iconColor: delegateRoot.isCurrent ? Theme.accent : Theme.muted
                iconSize: Constants.sizeMd
                flat: true
                Layout.alignment: Qt.AlignVCenter
                visible: !delegateRoot.isImg && !delegateRoot.isColor
            }

            ThemedText {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                visible: !delegateRoot.isImg && !delegateRoot.isColor
                text: delegateRoot.isCurrent && delegateRoot.isUrl ? delegateRoot.urlHost + "\n" + delegateRoot.urlPath : delegateRoot.itemText
                textFormat: Text.PlainText
                color: delegateRoot.isCurrent ? Theme.accent : Theme.fg
                font.bold: delegateRoot.isCurrent
                customSize: delegateRoot.isCurrent && delegateRoot.isUrl ? 11 : Constants.sizeSm
                elide: delegateRoot.isCurrent ? Text.ElideNone : Text.ElideRight
                maximumLineCount: delegateRoot.isCurrent ? 2 : 1
                wrapMode: delegateRoot.isCurrent ? Text.Wrap : Text.NoWrap
            }

            ThemedText {
                text: delegateRoot.normalizedText
                color: delegateRoot.isCurrent ? Theme.accent : Theme.fg
                font.bold: delegateRoot.isCurrent
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
                visible: delegateRoot.isColor
                scale: delegateRoot.isCurrent ? 1.02 : 1
                transformOrigin: Item.Left

                Behavior on color {
                    ColorAnimation {
                        duration: Constants.animNormal
                    }

                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Constants.animNormal
                        easing.type: Easing.OutQuint
                    }

                }

            }

            Item {
                Layout.preferredWidth: 88
                Layout.preferredHeight: 44
                Layout.alignment: Qt.AlignVCenter
                visible: delegateRoot.isImg

                Rectangle {
                    anchors.fill: parent
                    radius: Constants.sizeSm
                    color: Theme.bgTertiary
                    border.width: 1
                    border.color: Theme.border
                }

                Image {
                    id: clipThumb

                    anchors.fill: parent
                    anchors.margins: 2
                    fillMode: Image.PreserveAspectCrop
                    source: delegateRoot.isImg && delegateRoot.itemId ? ("file:///tmp/quickshell-clipboard/" + delegateRoot.itemId + ".png") : ""
                    asynchronous: true
                    cache: true
                    smooth: true
                    mipmap: true
                }

            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Constants.size2Xs
                visible: delegateRoot.isImg

                ThemedText {
                    Layout.fillWidth: true
                    text: "Image"
                    color: delegateRoot.isCurrent ? Theme.accent : Theme.fg
                    font.bold: true
                    customSize: Constants.sizeSm
                }

                ThemedText {
                    Layout.fillWidth: true
                    text: "Press Space to preview"
                    color: Theme.muted
                    customSize: Constants.captionSize
                }

            }

            SvgIconButton {
                icon: "trash"
                iconColor: Theme.muted
                iconSize: Constants.sizeMd
                flat: true
                Layout.alignment: Qt.AlignVCenter
                enabled: !delegateRoot.isDeletingAnim
                opacity: hoverHandler.hovered || delegateRoot.isCurrent ? 1 : 0.55
                onClicked: delegateRoot.startDeleteAnimation()
            }

        }

        HoverHandler {
            id: hoverHandler

            enabled: !delegateRoot.isDeletingAnim
        }

        TapHandler {
            enabled: !delegateRoot.isDeletingAnim
            onTapped: delegateRoot.copyRequested(delegateRoot.itemId)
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

    Behavior on height {
        NumberAnimation {
            duration: Math.round(180 * Constants.durationFactor)
            easing.type: Easing.InOutCubic
            onRunningChanged: {
                if (!running && delegateRoot.isDeletingAnim)
                    delegateRoot.deleteRequested(delegateRoot.itemFullLine);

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
