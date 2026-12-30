import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

Card {
    id: depsRoot

    required property int specsWidth
    property var parsedInfo: ({
    })
    readonly property var requiredPackages: packages("Depends On")
    readonly property var buildPackages: packages("Make Deps")
    readonly property var optionalPackages: (parsedInfo["Optional Deps"] || "").split("\n").filter((line) => {
        return line && line !== "None";
    }).map((line) => {
        return parseOptional(line);
    })
    readonly property bool hasDependencies: requiredPackages.length + buildPackages.length + optionalPackages.length > 0

    function packages(key) {
        return (parsedInfo[key] || "").split(/\s+/).filter((item) => {
            return item && item !== "None";
        });
    }

    function parseOptional(line) {
        const installed = line.endsWith(" [installed]");
        const entry = line.replace(/ \[installed\]$/, "");
        const separator = entry.indexOf(": ");
        return {
            "name": separator < 0 ? entry : entry.slice(0, separator),
            "description": separator < 0 ? "" : entry.slice(separator + 2),
            "installed": installed
        };
    }

    visible: hasDependencies
    Layout.fillWidth: true
    cardRadius: Constants.sizeSm
    useBorder: true
    borderColor: Theme.border
    backgroundColor: Theme.bgTertiary
    contentPadding: Constants.sizeLg

    ColumnLayout {
        id: depsCol

        anchors.fill: parent
        spacing: Constants.sizeMd

        RowLayout {
            spacing: Constants.sizeXs

            SvgIcon {
                icon: "box"
                iconSize: Constants.sizeMd
                iconColor: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                flat: true
            }

            ThemedText {
                text: "DEPENDENCIES"
                font.bold: true
                font.letterSpacing: Constants.sectionLetterSpacing
                customSize: Constants.captionSize
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
            }

        }

        Repeater {
            model: [{
                "title": "Required",
                "packages": depsRoot.requiredPackages
            }, {
                "title": "Build",
                "packages": depsRoot.buildPackages
            }]

            delegate: ColumnLayout {
                id: group

                required property var modelData

                Layout.fillWidth: true
                spacing: Constants.sizeXs
                visible: modelData.packages.length > 0

                ThemedText {
                    text: group.modelData.title + " (" + group.modelData.packages.length + ")"
                    font.bold: true
                }

                Flow {
                    id: chips

                    Layout.fillWidth: true
                    spacing: Constants.sizeXs

                    Repeater {
                        model: group.modelData.packages

                        delegate: Rectangle {
                            required property string modelData

                            width: Math.min(chips.width, chipLabel.implicitWidth + Constants.sizeXl)
                            height: chipLabel.implicitHeight + Constants.sizeSm
                            radius: Constants.sizeXs
                            color: Theme.bgSecondary

                            ThemedText {
                                id: chipLabel

                                anchors.centerIn: parent
                                width: Math.max(0, parent.width - Constants.sizeXl)
                                text: parent.modelData
                                textFormat: Text.PlainText
                                wrapMode: Text.WrapAnywhere
                            }

                        }

                    }

                }

            }

        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Constants.sizeXs
            visible: depsRoot.optionalPackages.length > 0

            ThemedText {
                text: "Optional (" + depsRoot.optionalPackages.length + ")"
                font.bold: true
            }

            Repeater {
                model: depsRoot.optionalPackages

                delegate: ColumnLayout {
                    id: optionalRow

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: Constants.sizeXs

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: Constants.hairline
                        color: Theme.border
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Constants.sizeSm

                        ThemedText {
                            text: optionalRow.modelData.name
                            textFormat: Text.PlainText
                            Layout.preferredWidth: depsRoot.specsWidth / 2
                            wrapMode: Text.Wrap
                        }

                        ThemedText {
                            text: optionalRow.modelData.description
                            textFormat: Text.PlainText
                            color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                        }

                        ThemedText {
                            visible: optionalRow.modelData.installed
                            text: "Installed"
                            customSize: Constants.captionSize
                            font.bold: true
                        }

                    }

                }

            }

        }

    }

}
