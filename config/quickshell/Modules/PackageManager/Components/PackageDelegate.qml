import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Components

Item {
    id: delegateRoot

    required property int index
    required property string name
    required property string version
    required property string repo
    required property string source
    required property string description
    required property bool installed
    required property bool selected
    property var rootRef
    property var listViewRef
    readonly property bool isCurrent: listViewRef.currentIndex === index && listViewRef.activeFocus
    readonly property bool isSelected: selected
    property bool isDetailLoading: false
    property string pkgSize: ""
    property string pkgInstallDate: ""
    property string pkgReason: ""
    property string pkgLicense: ""

    function loadDetails() {
        isDetailLoading = true;
        pkgSize = "";
        pkgInstallDate = "";
        pkgReason = "";
        pkgLicense = "";
        let cmd = installed ? ["pacman", "-Qi", name] : ["pacman", "-Si", name];
        infoProc.command = cmd;
        infoProc.running = false;
        infoProc.running = true;
    }

    Component.onCompleted: loadDetails()
    width: listViewRef.cellWidth - Constants.sizeSm
    height: listViewRef.cellHeight - Constants.sizeSm

    Process {
        id: infoProc

        onExited: function(code) {
            if (code === 0) {
                let lines = infoOutput.text.split('\n');
                for (let i = 0; i < lines.length; i++) {
                    let line = lines[i];
                    if (line.indexOf("Installed Size") !== -1 || line.indexOf("Download Size") !== -1) {
                        delegateRoot.pkgSize = line.split(":")[1].trim();
                    } else if (line.indexOf("Install Date") !== -1) {
                        let raw = line.split(":", 2)[1].trim();
                        let match = raw.match(/(\d{4}-\d{2}-\d{2})/);
                        delegateRoot.pkgInstallDate = match ? match[1] : raw.split(" ").slice(0, 4).join(" ");
                    } else if (line.indexOf("Install Reason") !== -1) {
                        let r = line.split(":")[1].trim();
                        if (r === "Explicitly installed")
                            delegateRoot.pkgReason = "Explicit";
                        else if (r.indexOf("dependency") !== -1)
                            delegateRoot.pkgReason = "Dependency";
                        else
                            delegateRoot.pkgReason = r;
                    } else if (line.indexOf("Licenses") !== -1) {
                        delegateRoot.pkgLicense = line.split(":")[1].trim();
                    }
                }
            }
            delegateRoot.isDetailLoading = false;
        }

        stdout: StdioCollector {
            id: infoOutput
        }

    }

    // Card Container
    Card {
        id: cardBg

        anchors.fill: parent
        contentPadding: Constants.sizeMd
        cardRadius: Constants.sizeSm
        useBorder: true
        interactionPressed: cardTap.pressed
        backgroundColor: (delegateRoot.isSelected || delegateHover.hovered) ? Theme.bgSecondary : Theme.bgTertiary
        borderColor: delegateRoot.isCurrent || delegateRoot.isSelected ? Theme.accent : Theme.border

        ColumnLayout {
            anchors.fill: parent
            spacing: Constants.sizeXs

            // Top Row: Icon container + Text + Checkbox
            RowLayout {
                Layout.fillWidth: true
                spacing: Constants.sizeSm

                // Icon container
                Rectangle {
                    implicitWidth: Constants.size4Xl
                    implicitHeight: Constants.size4Xl
                    radius: Constants.sizeXs
                    color: Theme.bgSecondary

                    Image {
                        id: pkgIcon

                        anchors.centerIn: parent
                        source: Quickshell.iconPath(delegateRoot.name, true) || ""
                        sourceSize.width: Constants.size2Xl + Constants.size3Xs
                        sourceSize.height: Constants.size2Xl + Constants.size3Xs
                        visible: status === Image.Ready
                    }

                    SvgIcon {
                        icon: "box"
                        iconSize: Constants.sizeXl + Constants.size3Xs
                        iconColor: Theme.muted
                        anchors.centerIn: parent
                        visible: !pkgIcon.visible
                        flat: true
                    }

                }

                // Name and version column
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Constants.size2Xs

                    ThemedText {
                        text: delegateRoot.name
                        font.bold: true
                        customSize: Constants.sizeMd
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    ThemedText {
                        text: delegateRoot.version
                        customSize: Constants.captionSize
                        color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                }

                // Checkbox
                Rectangle {
                    visible: rootRef.actionMode !== "update" || delegateRoot.source === "AUR"
                    implicitWidth: Constants.sizeXl
                    implicitHeight: Constants.sizeXl
                    radius: Constants.size2Xs
                    color: delegateRoot.isSelected ? Theme.accent : (delegateHover.hovered ? Theme.bgHover : Qt.alpha(Theme.bg, 0))
                    border.width: delegateRoot.isSelected ? 0 : Constants.hairline
                    border.color: Theme.muted

                    SvgIcon {
                        anchors.centerIn: parent
                        icon: "check"
                        iconSize: Constants.sizeSm
                        iconColor: Theme.bg
                        visible: delegateRoot.isSelected
                        flat: true
                    }

                    TapHandler {
                        onTapped: rootRef.toggleSelect(delegateRoot.name)
                    }

                }

            }

            // Description
            ThemedText {
                text: delegateRoot.description
                customSize: Constants.sizeSm
                color: Theme.fg
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.fillHeight: true
                verticalAlignment: Text.AlignTop
            }

            // Footer: Status, size and details
            RowLayout {
                Layout.fillWidth: true
                spacing: Constants.sizeXs

                Rectangle {
                    visible: repoLabel.text.length > 0
                    implicitWidth: repoLabel.implicitWidth + Constants.sizeLg
                    implicitHeight: Constants.size2Xl
                    radius: height / 2
                    color: delegateRoot.installed ? Theme.bgSecondary : Theme.bgTertiary
                    border.color: Theme.border
                    border.width: delegateRoot.installed ? 0 : Constants.hairline

                    ThemedText {
                        id: repoLabel

                        anchors.centerIn: parent
                        text: {
                            if (delegateRoot.installed)
                                return "Installed";

                            let r = (delegateRoot.source === "AUR" ? "aur" : delegateRoot.repo).toLowerCase();
                            if (r === "aur")
                                return "AUR";

                            return delegateRoot.repo.charAt(0).toUpperCase() + delegateRoot.repo.slice(1);
                        }
                        customSize: Constants.captionSize
                        font.bold: delegateRoot.installed
                        color: Theme.fg
                    }

                }

                ThemedText {
                    text: delegateRoot.isDetailLoading ? "…" : delegateRoot.pkgSize
                    customSize: Constants.captionSize
                    color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                Rectangle {
                    implicitWidth: detailsRow.implicitWidth + Constants.sizeXl
                    implicitHeight: Constants.size3Xl
                    radius: Constants.sizeXs
                    color: moreInfoHover.hovered ? Theme.bgHover : Theme.bgSecondary

                    Row {
                        id: detailsRow

                        anchors.centerIn: parent
                        spacing: Constants.size2Xs

                        ThemedText {
                            id: moreInfoText

                            anchors.verticalCenter: parent.verticalCenter
                            text: "Details"
                        }

                        SvgIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            icon: "chevron-right"
                            iconSize: Constants.sizeMd
                            iconColor: moreInfoText.color
                            flat: true
                        }

                    }

                    HoverHandler {
                        id: moreInfoHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: rootRef.showPackageDetails(delegateRoot.name, delegateRoot.installed)
                    }

                }

            }

        }

        Behavior on borderColor {
            ColorAnimation {
                duration: Constants.animFast
            }

        }

    }

    HoverHandler {
        id: delegateHover
    }

    TapHandler {
        id: cardTap

        onTapped: {
            listViewRef.forceActiveFocus();
            if (listViewRef.currentIndex === delegateRoot.index)
                listViewRef.currentIndex = -1;
            else
                listViewRef.currentIndex = delegateRoot.index;
        }
    }

}
