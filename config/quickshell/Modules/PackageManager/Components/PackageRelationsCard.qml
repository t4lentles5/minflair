import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Card {
    id: relRoot

    property var parsedInfo: ({
    })
    readonly property bool hasRelations: (relRoot.getValue("Provides", "None") !== "None") || (relRoot.getValue("Conflicts With", "None") !== "None") || (relRoot.getValue("Replaces", "None") !== "None")

    function getValue(key, defaultVal) {
        return (parsedInfo && parsedInfo[key] !== undefined) ? parsedInfo[key] : defaultVal;
    }

    Layout.fillWidth: true
    cardRadius: Constants.sizeSm
    useBorder: true
    borderColor: Theme.border
    backgroundColor: Theme.bgTertiary
    contentPadding: Constants.sizeLg
    visible: hasRelations

    ColumnLayout {
        id: relCol

        anchors.fill: parent
        spacing: Constants.sizeSm

        RowLayout {
            spacing: Constants.sizeXs
            Layout.bottomMargin: Constants.size3Xs

            SvgIcon {
                icon: "commit"
                iconSize: Constants.sizeMd
                iconColor: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                flat: true
            }

            ThemedText {
                text: "PACKAGE RELATIONS"
                font.bold: true
                font.letterSpacing: Constants.sectionLetterSpacing
                customSize: Constants.captionSize
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
            }

        }

        // Provides
        RowLayout {
            Layout.fillWidth: true
            visible: relRoot.getValue("Provides", "None") !== "None"

            ThemedText {
                text: "Provides"
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                customSize: Constants.sizeSm
                Layout.preferredWidth: 100
            }

            ThemedText {
                text: relRoot.getValue("Provides", "")
                color: Theme.fg
                customSize: Constants.sizeSm
                Layout.fillWidth: true
                wrapMode: Text.Wrap
            }

        }

        // Conflicts With
        RowLayout {
            Layout.fillWidth: true
            visible: relRoot.getValue("Conflicts With", "None") !== "None"

            ThemedText {
                text: "Conflicts"
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                customSize: Constants.sizeSm
                Layout.preferredWidth: 100
            }

            ThemedText {
                text: relRoot.getValue("Conflicts With", "")
                color: Theme.accentComplementary
                customSize: Constants.sizeSm
                Layout.fillWidth: true
                wrapMode: Text.Wrap
            }

        }

        // Replaces
        RowLayout {
            Layout.fillWidth: true
            visible: relRoot.getValue("Replaces", "None") !== "None"

            ThemedText {
                text: "Replaces"
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                customSize: Constants.sizeSm
                Layout.preferredWidth: 100
            }

            ThemedText {
                text: relRoot.getValue("Replaces", "")
                color: Theme.fg
                customSize: Constants.sizeSm
                Layout.fillWidth: true
                wrapMode: Text.Wrap
            }

        }

    }

}
