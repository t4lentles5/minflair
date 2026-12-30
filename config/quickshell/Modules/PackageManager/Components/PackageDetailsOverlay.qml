import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components

Rectangle {
    id: detailsOverlay

    readonly property int specsWidth: 320
    property var managerRoot
    property string pkgName: managerRoot && managerRoot.currentDetailPkg ? managerRoot.currentDetailPkg.name : ""
    property string detailText: managerRoot ? managerRoot.currentDetailText : ""
    property var parsedInfo: {
        let text = detailText;
        let result = {
        };
        if (text === "Loading details..." || text.indexOf("Could not load") !== -1)
            return result;

        let lines = text.split("\n");
        let currentKey = "";
        let currentVal = "";
        for (let i = 0; i < lines.length; i++) {
            let line = lines[i];
            if (line.trim() === "")
                continue;

            if (line.startsWith(" ") && currentKey !== "") {
                currentVal += (currentKey === "Optional Deps" ? "\n" : " ") + line.trim();
                result[currentKey] = currentVal;
                continue;
            }
            let idx = line.indexOf(" : ");
            if (idx !== -1) {
                currentKey = line.substring(0, idx).trim();
                currentVal = line.substring(idx + 3).trim();
                result[currentKey] = currentVal;
            }
        }
        return result;
    }
    readonly property bool isInstalled: {
        if (managerRoot && managerRoot.currentDetailPkg && managerRoot.currentDetailPkg.installed !== undefined)
            return managerRoot.currentDetailPkg.installed;

        return parsedInfo["Install Date"] !== undefined || parsedInfo["Install Reason"] !== undefined;
    }
    readonly property bool isSelected: {
        if (!managerRoot || !managerRoot.selectedPackages)
            return false;

        return managerRoot.selectedPackages.indexOf(detailsOverlay.pkgName) !== -1;
    }

    color: Theme.opaqueBg
    opacity: visible ? 1 : 0
    z: 100
    onVisibleChanged: {
        if (visible)
            forceActiveFocus();
        else if (managerRoot && typeof managerRoot.triggerDelayedFocus === "function")
            managerRoot.triggerDelayedFocus();
    }
    Keys.onEscapePressed: {
        detailsOverlay.visible = false;
    }

    MouseArea {
        anchors.fill: parent
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Constants.sizeLg
        spacing: Constants.sizeMd

        // Top Navigation Bar
        RowLayout {
            Layout.fillWidth: true
            spacing: Constants.sizeSm

            Rectangle {
                implicitHeight: Constants.size3Xl
                implicitWidth: backRow.implicitWidth + Constants.sizeXl
                radius: Constants.sizeXs
                color: backHover.hovered ? Theme.bgHover : Theme.bgSecondary
                border.width: Constants.hairline
                border.color: Theme.border

                RowLayout {
                    id: backRow

                    anchors.centerIn: parent
                    spacing: Constants.sizeXs

                    SvgIcon {
                        icon: "chevron-left"
                        iconSize: Constants.sizeMd
                        iconColor: Theme.fg
                        flat: true
                    }

                    ThemedText {
                        text: "Back to Packages"
                        customSize: Constants.sizeSm
                        font.bold: true
                        color: Theme.fg
                    }

                }

                HoverHandler {
                    id: backHover

                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: detailsOverlay.visible = false
                }

            }

            ThemedText {
                text: parsedInfo["Repository"] || "Package details"
                customSize: Constants.sizeSm
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

        }

        // Loading or Error State
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: Object.keys(parsedInfo).length === 0

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Constants.sizeMd

                SvgIcon {
                    icon: detailsOverlay.detailText.indexOf("Could not load") !== -1 ? "warning" : "refresh"
                    iconSize: Constants.size3Xl
                    iconColor: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                    Layout.alignment: Qt.AlignHCenter
                    flat: true
                }

                ThemedText {
                    text: detailsOverlay.detailText === "Loading details..." ? "Loading package details..." : (detailsOverlay.detailText.indexOf("Could not load") !== -1 ? "Could not load package details" : "")
                    color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                    customSize: Constants.sizeMd
                    Layout.alignment: Qt.AlignHCenter
                }

            }

        }

        // Main Content (Hero + 2-Column Details)
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            visible: Object.keys(parsedInfo).length > 0
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            contentWidth: availableWidth

            ColumnLayout {
                width: parent.width
                spacing: Constants.sizeLg

                // 1. Hero Card
                PackageDetailsHero {
                    pkgName: detailsOverlay.pkgName
                    parsedInfo: detailsOverlay.parsedInfo
                    isInstalled: detailsOverlay.isInstalled
                    isSelected: detailsOverlay.isSelected
                    managerRoot: detailsOverlay.managerRoot
                }

                // 2. Two-Column Split Layout
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Constants.sizeLg
                    Layout.alignment: Qt.AlignTop

                    ColumnLayout {
                        id: mainColumn

                        visible: dependencies.hasDependencies || relations.hasRelations
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        spacing: Constants.sizeLg

                        // Card: Dependencies
                        PackageDependenciesCard {
                            id: dependencies

                            specsWidth: detailsOverlay.specsWidth
                            parsedInfo: detailsOverlay.parsedInfo
                        }

                        // Card: Package Relations
                        PackageRelationsCard {
                            id: relations

                            parsedInfo: detailsOverlay.parsedInfo
                        }

                    }

                    // RIGHT COLUMN (Sidebar Specs & Links)
                    ColumnLayout {
                        Layout.preferredWidth: detailsOverlay.specsWidth
                        Layout.fillWidth: !mainColumn.visible
                        Layout.maximumWidth: mainColumn.visible ? detailsOverlay.specsWidth : Infinity
                        Layout.alignment: Qt.AlignTop
                        spacing: Constants.sizeLg

                        // Card: Specifications
                        PackageSpecsCard {
                            parsedInfo: detailsOverlay.parsedInfo
                        }

                        // Card: External Resources
                        PackageResourcesCard {
                            parsedInfo: detailsOverlay.parsedInfo
                        }

                    }

                }

            }

        }

    }

    Behavior on opacity {
        NumberAnimation {
            duration: Constants.animFast
        }

    }

}
