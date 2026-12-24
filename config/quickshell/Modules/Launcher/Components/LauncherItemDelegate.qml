import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components

Item {
    id: delegateRoot

    required property var modelData
    required property int index
    required property string query
    required property int rowHeight
    required property int actionHeight
    required property bool isCurrent
    required property bool isExpanded
    property int currentActionIndex: -1
    readonly property bool isApp: modelData.type === "app"
    readonly property int actionCount: modelData.actions?.length ?? 0
    readonly property bool hasActions: actionCount > 0
    readonly property string subtitle: modelData.subtitle || ""

    signal toggleExpanded()
    signal launchRequested(string exec, bool inTerminal)
    signal activateRequested()

    function escapeText(value) {
        return value.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    function highlightedName() {
        const name = modelData.name;
        const term = query.trim().replace(/^>\s*/, "");
        const start = name.toLowerCase().indexOf(term.toLowerCase());
        if (!term || start < 0 || (!isApp && modelData.type !== "command"))
            return escapeText(name);

        return escapeText(name.slice(0, start)) + '<font color="' + Theme.accent + '"><b>'
            + escapeText(name.slice(start, start + term.length)) + '</b></font>' + escapeText(name.slice(start + term.length));
    }

    onIsExpandedChanged: {
        if (!isExpanded)
            currentActionIndex = -1;
    }

    width: ListView.view.width
    height: rowHeight + (isExpanded ? actions.implicitHeight + Constants.sizeXs : 0)
    z: 2
    clip: true

    Rectangle {
        id: mainContent

        width: parent.width
        height: delegateRoot.rowHeight
        radius: Constants.panelCardRadius
        color: hover.hovered && !delegateRoot.isCurrent ? Theme.bgTertiary : Qt.alpha(Theme.bg, 0)

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton && delegateRoot.hasActions)
                    delegateRoot.toggleExpanded();
                else if (mouse.button === Qt.LeftButton)
                    delegateRoot.activateRequested();
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Constants.sizeLg
            anchors.rightMargin: Constants.sizeSm
            spacing: Constants.sizeSm

            Item {
                Layout.preferredWidth: Constants.size2Xl + Constants.size2Xs
                Layout.preferredHeight: Layout.preferredWidth

                Image {
                    id: appIcon

                    anchors.fill: parent
                    sourceSize: Qt.size(Constants.size5Xl, Constants.size5Xl)
                    source: {
                        if (!delegateRoot.isApp || !delegateRoot.modelData.icon)
                            return "";
                        let path = delegateRoot.modelData.icon;
                        if (path.startsWith("$HOME"))
                            path = Quickshell.env("HOME") + path.substring(5);
                        else if (path.startsWith("~"))
                            path = Quickshell.env("HOME") + path.substring(1);
                        if (path.startsWith("/") || path.startsWith("file://"))
                            return path.startsWith("file://") ? path : "file://" + path;
                        return Quickshell.iconPath(path, true);
                    }
                    fillMode: Image.PreserveAspectFit
                    visible: status === Image.Ready
                }

                SvgIcon {
                    anchors.centerIn: parent
                    visible: !appIcon.visible
                    icon: delegateRoot.modelData.symbol || "rocket"
                    iconSize: Constants.size2Xl
                    flat: true
                    iconColor: delegateRoot.isCurrent ? Theme.accent : Theme.fg
                }
            }

            Item {
                id: labels

                property real reveal: delegateRoot.isCurrent && delegateRoot.subtitle !== "" ? 1 : 0

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0

                Behavior on reveal {
                    NumberAnimation {
                        duration: Constants.animFast
                        easing.type: Easing.InOutSine
                    }
                }

                ThemedText {
                    id: title

                    width: parent.width
                    y: (parent.height - height - labels.reveal * (description.height + Constants.size3Xs)) / 2
                    text: delegateRoot.highlightedName()
                    textFormat: Text.StyledText
                    customSize: Constants.sizeMd
                    font.weight: delegateRoot.isCurrent ? Font.DemiBold : Font.Normal
                    elide: Text.ElideRight
                }

                ThemedText {
                    id: description

                    anchors.top: title.bottom
                    anchors.topMargin: Constants.size3Xs
                    width: parent.width
                    opacity: labels.reveal
                    visible: opacity > 0
                    text: delegateRoot.subtitle
                    textFormat: Text.PlainText
                    customSize: Constants.captionSize
                    color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                    elide: Text.ElideRight
                }
            }

            SvgIconButton {
                icon: "chevron-right"
                iconSize: Constants.sizeLg
                padding: Constants.sizeXs
                visible: delegateRoot.hasActions
                iconColor: delegateRoot.isCurrent ? Theme.fg : Theme.muted
                rotation: delegateRoot.isExpanded ? 90 : 0
                flat: true
                onClicked: delegateRoot.toggleExpanded()
                Behavior on rotation {
                    NumberAnimation { duration: Constants.animFast; easing.type: Easing.OutCubic }
                }
            }

            SvgIcon {
                visible: delegateRoot.isCurrent && delegateRoot.currentActionIndex < 0
                flat: true
                icon: "corner-down-left"
                iconSize: Constants.sizeLg
                iconColor: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
            }
        }
    }

    Column {
        id: actions

        y: delegateRoot.rowHeight
        x: Constants.size4Xl + Constants.sizeXs
        width: parent.width - x - Constants.sizeXs
        spacing: Constants.size2Xs
        enabled: delegateRoot.isExpanded
        visible: delegateRoot.height > delegateRoot.rowHeight

        Repeater {
            model: delegateRoot.hasActions && (delegateRoot.isExpanded || delegateRoot.height > delegateRoot.rowHeight)
                ? delegateRoot.modelData.actions : null

            Rectangle {
                id: action

                required property var modelData
                required property int index
                readonly property bool selected: delegateRoot.currentActionIndex === index

                width: actions.width
                height: delegateRoot.actionHeight
                radius: Constants.sizeSm
                color: selected || actionHover.hovered ? Theme.bgSecondary : Qt.alpha(Theme.bgSecondary, 0)

                Behavior on color {
                    ColorAnimation { duration: Constants.animFast }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Constants.sizeXs
                    anchors.rightMargin: Constants.sizeXs
                    spacing: Constants.sizeXs

                    SvgIcon {
                        flat: true
                        iconSize: Constants.sizeMd
                        iconColor: Theme.accent
                        icon: {
                            const name = action.modelData.name.toLowerCase();
                            if (/private|incognito/.test(name))
                                return "eye-off";
                            if (name.includes("window"))
                                return "window";
                            return name.startsWith("new ") ? "plus" : "arrow-up-right";
                        }
                    }

                    ThemedText {
                        Layout.fillWidth: true
                        text: action.modelData.name
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                    }

                    SvgIcon {
                        visible: action.selected
                        icon: "corner-down-left"
                        flat: true
                        iconSize: Constants.sizeLg
                    }
                }

                HoverHandler {
                    id: actionHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler { onTapped: delegateRoot.launchRequested(action.modelData.exec, false) }
            }
        }
    }

    Behavior on height {
        NumberAnimation { duration: Constants.animNormal; easing.type: Easing.OutCubic }
    }
}
