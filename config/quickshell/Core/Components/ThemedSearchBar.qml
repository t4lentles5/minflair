import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Services

FocusScope {
    id: root

    property int customSize: Constants.sizeSm
    property alias text: searchInput.text
    property string searchIcon: "search"
    property string statusText: ""
    property string placeholderText: "Search..."
    property int preferredHeight: Constants.size4Xl
    property bool showClearButton: true
    property bool autoFocus: true
    property alias textField: searchInput
    property color backgroundColor: hover.hovered ? Theme.bgSecondary : Theme.bgTertiary
    property int backgroundRadius: Constants.sizeSm

    signal searchRequested(string text)
    signal accepted()

    Keys.forwardTo: [searchInput]
    Layout.fillWidth: true
    Layout.preferredHeight: preferredHeight

    HoverHandler {
        id: hover
    }

    Rectangle {
        id: bgRect

        anchors.fill: parent
        color: root.backgroundColor
        radius: root.backgroundRadius

        Behavior on color {
            ColorAnimation {
                duration: Constants.animFast
            }

        }

    }

    // Fade the focused surface separately to avoid interpolating opaque and tinted RGB values.
    Rectangle {
        anchors.fill: bgRect
        radius: bgRect.radius
        color: Theme.opaqueBg
        opacity: searchInput.activeFocus ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Constants.animFast
                easing.type: Easing.OutCubic
            }

        }

    }

    Rectangle {
        anchors.fill: bgRect
        radius: bgRect.radius
        color: Qt.alpha(Theme.bg, 0)
        border.width: Constants.hairline
        border.color: searchInput.activeFocus ? Qt.alpha(Theme.fg, Constants.secondaryTextOpacity) : (hover.hovered ? Theme.muted : Theme.border)

        Behavior on border.color {
            ColorAnimation {
                duration: Constants.animFast
            }

        }

    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Constants.sizeLg
        anchors.rightMargin: Constants.sizeLg

        SvgIcon {
            icon: root.searchIcon
            iconColor: Theme.muted
            iconSize: Constants.sizeLg
            flat: true
        }

        TextField {
            id: searchInput

            focus: root.autoFocus
            Layout.fillWidth: true
            placeholderText: root.placeholderText
            placeholderTextColor: Theme.muted
            font.family: Constants.fontFamily
            font.pixelSize: Math.round(root.customSize * SettingsService.fontScale)
            color: Theme.fg
            selectByMouse: true
            background: null
            onTextChanged: root.searchRequested(text)
            onAccepted: root.accepted()
        }

        ThemedText {
            visible: text !== ""
            text: root.statusText
            textFormat: Text.PlainText
            customSize: Constants.captionSize
            color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
        }

        SvgIconButton {
            id: clearButton

            visible: root.showClearButton && searchInput.text !== ""
            icon: "x"
            iconColor: Theme.muted
            iconSize: Constants.sizeMd
            flat: true
            onClicked: {
                searchInput.text = "";
                searchInput.forceActiveFocus();
            }
        }

    }

}
