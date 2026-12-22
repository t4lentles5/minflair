import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components
import qs.Core.Utils

Card {
    id: heroRoot

    property string pkgName: ""
    property var parsedInfo: ({
    })
    property bool isInstalled: false
    property bool isSelected: false
    property var managerRoot

    function getValue(key, defaultVal) {
        return (parsedInfo && parsedInfo[key] !== undefined) ? parsedInfo[key] : defaultVal;
    }

    Layout.fillWidth: true
    cardRadius: Constants.sizeMd
    useBorder: true
    borderColor: Theme.border
    backgroundColor: Theme.bgTertiary
    contentPadding: Constants.sizeLg

    RowLayout {
        id: heroLayout

        anchors.fill: parent
        spacing: Constants.sizeLg

        // Large App Icon
        Rectangle {
            implicitWidth: Constants.size5Xl
            implicitHeight: Constants.size5Xl
            radius: Constants.sizeSm
            color: Theme.bgTertiary
            border.color: Theme.border
            border.width: Constants.hairline
            Layout.alignment: Qt.AlignTop

            Image {
                id: pkgIcon

                anchors.centerIn: parent
                source: heroRoot.pkgName !== "" ? (Quickshell.iconPath(heroRoot.pkgName, true) || "") : ""
                sourceSize.width: Constants.size3Xl
                sourceSize.height: Constants.size3Xl
                visible: status === Image.Ready
            }

            SvgIcon {
                icon: "box"
                iconSize: Constants.size2Xl
                iconColor: Theme.muted
                anchors.centerIn: parent
                visible: !pkgIcon.visible
                flat: true
            }

        }

        // Details Column
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Constants.sizeXs
            Layout.alignment: Qt.AlignTop

            // Top Header: Title + Badges + Action Buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: Constants.sizeXs

                ThemedText {
                    text: heroRoot.pkgName
                    font.bold: true
                    customSize: Constants.sizeXl
                    elide: Text.ElideRight
                    color: Theme.fg
                }

                ThemedText {
                    text: heroRoot.getValue("Version", "")
                    color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Rectangle {
                    readonly property bool outdated: !heroRoot.isInstalled && heroRoot.getValue("Out-of-date", "No") !== "No"

                    radius: Constants.sizeXs
                    implicitHeight: statusLabel.implicitHeight + Constants.sizeXs
                    implicitWidth: statusLabel.implicitWidth + Constants.sizeLg
                    color: Theme.bgSecondary

                    ThemedText {
                        id: statusLabel

                        anchors.centerIn: parent
                        text: heroRoot.isInstalled ? "Installed" : (parent.outdated ? "Out-of-date" : "Not Installed")
                        customSize: Constants.captionSize
                        font.bold: true
                    }

                }

                // Batch Selection Button
                Rectangle {
                    visible: heroRoot.managerRoot !== null
                    width: Constants.size2Xl
                    height: Constants.size2Xl
                    radius: Constants.sizeXs
                    color: heroRoot.isSelected ? Theme.accent : (batchHover.hovered ? Theme.bgHover : Theme.bgTertiary)
                    border.width: heroRoot.isSelected ? 0 : Constants.hairline
                    border.color: heroRoot.isSelected ? Theme.accent : Theme.border
                    Layout.alignment: Qt.AlignVCenter

                    SvgIcon {
                        anchors.centerIn: parent
                        icon: "check"
                        iconSize: Constants.sizeMd
                        iconColor: Theme.bg
                        visible: heroRoot.isSelected
                        flat: true
                    }

                    HoverHandler {
                        id: batchHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: {
                            if (heroRoot.managerRoot)
                                heroRoot.managerRoot.toggleSelect(heroRoot.pkgName);

                        }
                    }

                }

            }

            // Description
            ThemedText {
                text: heroRoot.getValue("Description", "No description available")
                customSize: Constants.sizeSm
                color: Theme.fg
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }

        }

    }

}
