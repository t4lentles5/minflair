import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Card {
    id: root

    backgroundColor: Theme.bgTertiary
    clip: true
    cardRadius: Constants.panelCardRadius
    contentPadding: Constants.panelCardPadding
    implicitWidth: 420
    implicitHeight: (GithubService.username !== "" ? profileLayout.implicitHeight : errorLayout.implicitHeight) + root.contentPadding * 2

    ColumnLayout {
        id: profileLayout

        anchors.fill: parent
        spacing: Constants.sizeSm
        visible: GithubService.username !== ""

        RowLayout {
            id: headerRow

            Layout.fillWidth: true

            TapHandler {
                onTapped: Qt.openUrlExternally("https://github.com/" + GithubService.username)
            }

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }

            SvgIcon {
                icon: "github"
                iconSize: Constants.sizeLg
                iconColor: Theme.fg
                flat: true
            }

            ThemedText {
                text: "GitHub"
                font.bold: true
                color: Theme.fg
                customSize: Constants.sizeMd
            }

            Item {
                Layout.fillWidth: true
            }

            ThemedText {
                text: "↗"
                color: Qt.alpha(Theme.fg, 0.7)
            }

        }

        GridLayout {
            Layout.fillWidth: true
            columns: stats.count
            uniformCellWidths: true
            columnSpacing: Constants.sizeXs
            rowSpacing: Constants.sizeSm

            Repeater {
                id: stats

                model: {
                    const items = [{
                        "label": "Stars",
                        "value": GithubService.totalStars
                    }, {
                        "label": "Repos",
                        "value": GithubService.publicRepos + (GithubService.hasToken ? GithubService.privateRepos : 0)
                    }, {
                        "label": "Forks",
                        "value": GithubService.totalForks
                    }];
                    if (GithubService.hasToken)
                        items.unshift({
                        "label": "Commits",
                        "value": GithubService.totalCommits
                    });

                    return items;
                }

                ColumnLayout {
                    id: stat

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: Constants.size3Xs

                    ThemedText {
                        text: stat.modelData.value
                        customSize: Constants.sizeLg
                        font.bold: true
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }

                    ThemedText {
                        text: stat.modelData.label
                        color: Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }

                }

            }

        }

        GithubContributionsWidget {
            id: calendar

            Layout.fillWidth: true
        }

        ThemedText {
            text: calendar.total.toLocaleString(Qt.locale(), "f", 0) + " contributions"
            color: Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
            visible: calendar.contributionData.length > 0 && calendar.total >= 0
        }

    }

    ColumnLayout {
        id: errorLayout

        anchors.fill: parent
        anchors.margins: Constants.sizeLg
        visible: GithubService.username === ""
        spacing: Constants.sizeSm

        Item {
            Layout.fillHeight: true
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 64
            height: 64
            radius: width / 2
            color: Theme.bgSecondary

            SvgIcon {
                anchors.centerIn: parent
                icon: "github"
                iconSize: Constants.size4Xl
                flat: true
                iconColor: Theme.accent
            }

        }

        Item {
            Layout.preferredHeight: Constants.sizeXs
        }

        ThemedText {
            text: "Username Required"
            color: Theme.fg
            customSize: Constants.sizeMd
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }

        ThemedText {
            text: "Configure your GitHub username in settings to view your statistics."
            color: Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
        }

        Item {
            Layout.preferredHeight: Constants.sizeXs
        }

        ThemedButton {
            text: "Configure"
            Layout.alignment: Qt.AlignHCenter
            onClicked: {
                AppState.pendingSettingsTab = 4;
                AppState.openWidget("minflair_settings");
            }
        }

        Item {
            Layout.fillHeight: true
        }

    }

}
