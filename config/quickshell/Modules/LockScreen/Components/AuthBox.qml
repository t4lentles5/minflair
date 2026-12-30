import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

ColumnLayout {
    id: root

    required property color surfaceColor
    required property bool capsLockActive
    required property bool authFailed
    required property bool authenticating

    signal activity()
    signal dismissError()
    signal submitPassword(string password)

    function clear() {
        input.clear();
        dismissError();
    }

    spacing: Constants.sizeXs
    onAuthFailedChanged: {
        if (authFailed) {
            input.clear();
            activity();
            shake.restart();
        }
    }

    ProfileAvatar {
        Layout.alignment: Qt.AlignHCenter
        enabled: false
    }

    ThemedText {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: ProfileService.displayName
        textFormat: Text.PlainText
        elide: Text.ElideRight
        customSize: Constants.sizeLg
        font.weight: Font.Medium
    }

    Rectangle {
        id: pill

        Layout.topMargin: Constants.sizeXs
        Layout.fillWidth: true
        implicitHeight: Math.max(Constants.size5Xl, submit.implicitHeight + Constants.sizeSm)
        radius: height / 2
        color: root.surfaceColor
        border.width: Constants.hairline
        border.color: root.authFailed ? Theme.accentComplementary : Theme.border

        SequentialAnimation {
            id: shake

            NumberAnimation {
                target: offset
                property: "x"
                to: -Constants.sizeXs
                duration: Constants.animFast / 3
            }

            NumberAnimation {
                target: offset
                property: "x"
                to: Constants.sizeXs
                duration: Constants.animFast / 3
            }

            NumberAnimation {
                target: offset
                property: "x"
                to: 0
                duration: Constants.animFast / 3
            }

        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Constants.size2Xl
            anchors.rightMargin: Constants.sizeLg
            spacing: Constants.sizeSm

            TextField {
                id: input

                Layout.fillWidth: true
                Layout.fillHeight: true
                background: null
                padding: 0
                focus: true
                Component.onCompleted: forceActiveFocus()
                readOnly: root.authenticating
                echoMode: TextInput.Password
                passwordMaskDelay: 0
                color: Theme.accent
                font.family: Constants.fontFamily
                font.letterSpacing: length ? Constants.size2Xs * SettingsService.fontScale : 0
                font.pixelSize: Constants.sizeMd * SettingsService.fontScale
                placeholderText: root.authenticating ? "Verifying…" : "Password"
                placeholderTextColor: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                Keys.onPressed: (event) => {
                    root.activity();
                    event.accepted = false;
                }
                Keys.onEscapePressed: root.clear()
                onTextEdited: {
                    root.activity();
                    root.dismissError();
                    pulse.restart();
                }
                onAccepted: {
                    if (length && !readOnly)
                        root.submitPassword(text);

                }

                SequentialAnimation {
                    id: pulse

                    NumberAnimation {
                        target: input
                        property: "opacity"
                        from: Constants.secondaryTextOpacity
                        to: 1
                        duration: Constants.animFast
                    }

                }

            }

            SvgIcon {
                Layout.alignment: Qt.AlignVCenter
                icon: "caps-lock"
                iconColor: Theme.fg
                iconSize: Constants.sizeLg
                flat: true
                opacity: root.capsLockActive ? Constants.secondaryIconOpacity : 0
                Accessible.role: Accessible.StaticText
                Accessible.name: "Caps Lock is on"
                Accessible.ignored: !root.capsLockActive

                Behavior on opacity {
                    NumberAnimation {
                        duration: Constants.animFast
                        easing.type: Easing.OutCubic
                    }

                }

            }

            SvgIconButton {
                id: submit

                icon: root.authenticating ? "reload" : "chevron-right"
                padding: Constants.sizeXs
                disabled: !input.length || root.authenticating
                flat: true
                bgColor: Qt.alpha(Theme.bg, 0)
                iconColor: disabled ? Theme.muted : Theme.fg
                onClicked: {
                    if (!disabled)
                        root.submitPassword(input.text);

                }
            }

        }

        Behavior on border.color {
            ColorAnimation {
                duration: Constants.animFast
            }

        }

        transform: Translate {
            id: offset
        }

    }

    ThemedText {
        Layout.alignment: Qt.AlignHCenter
        opacity: root.authFailed ? 1 : 0
        text: "Incorrect password. Please try again."
        color: Theme.fg
        font.bold: true
    }

}
