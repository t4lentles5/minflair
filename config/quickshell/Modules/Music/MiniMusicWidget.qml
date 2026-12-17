import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Music.Components

Item {
    id: root

    property var widget: null
    property var cavaData: CavaService.cavaData
    readonly property real artSize: metadataColumn.implicitHeight
    readonly property real playerWidth: 410
    readonly property bool isVisibleOnScreen: widget !== null && widget.isOpen !== undefined ? widget.isOpen : true

    implicitWidth: playerWidth
    implicitHeight: mainRow.implicitHeight
    width: implicitWidth
    height: implicitHeight

    ColumnLayout {
        id: mainRow

        anchors.fill: parent
        spacing: Constants.sizeMd

        RowLayout {
            id: playerColumn

            Layout.preferredWidth: root.playerWidth
            Layout.fillWidth: false
            Layout.fillHeight: false
            spacing: Constants.sizeLg

            // COVER ART
            Item {
                id: artSection

                Layout.preferredWidth: root.artSize
                Layout.preferredHeight: root.artSize
                Layout.alignment: Qt.AlignHCenter

                Image {
                    id: artImage

                    anchors.fill: parent
                    source: MprisService.activePlayer ? (MprisService.activePlayer.trackArtUrl || "") : ""
                    fillMode: Image.PreserveAspectCrop
                    mipmap: true
                    asynchronous: true
                    visible: false
                }

                Rectangle {
                    id: artMask

                    anchors.fill: parent
                    radius: Constants.sizeLg
                    antialiasing: true
                    visible: false
                }

                MultiEffect {
                    anchors.fill: parent
                    source: artImage
                    maskEnabled: true
                    // Keep a real 0..1 alpha ramp so the antialiased rounded
                    // corners are not promoted to fully opaque.
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                    visible: artImage.status === Image.Ready && MprisService.activePlayer !== null

                    maskSource: ShaderEffectSource {
                        visible: false
                        hideSource: true
                        smooth: true
                        sourceItem: artMask
                    }

                }

                Rectangle {
                    anchors.fill: parent
                    radius: Constants.sizeLg
                    color: Theme.bgSecondary
                    visible: artImage.status !== Image.Ready || MprisService.activePlayer === null

                    SvgIcon {
                        anchors.centerIn: parent
                        icon: "music"
                        iconSize: parent.width * 0.4
                        iconColor: Theme.accent
                        flat: true
                    }

                }

            }

            // METADATA
            ColumnLayout {
                id: metadataColumn

                Layout.fillWidth: true
                spacing: Constants.size2Xs

                RowLayout {
                    Rectangle {
                        visible: true
                        color: (!SettingsService.musicPlayer || SettingsService.musicPlayer === "" || SettingsService.musicPlayer === "none") ? Theme.accent : Theme.bgSecondary
                        radius: Constants.sizeSm
                        Layout.preferredHeight: Constants.size2Xl
                        Layout.preferredWidth: badgeLbl.implicitWidth + 24

                        ThemedText {
                            id: badgeLbl

                            anchors.centerIn: parent
                            text: (!SettingsService.musicPlayer || SettingsService.musicPlayer === "" || SettingsService.musicPlayer === "none") ? "Configure Player" : (MprisService.activePlayerName !== "" ? MprisService.activePlayerName : MprisService.getDisplayName(SettingsService.musicPlayer))
                            customSize: Constants.sizeXs + 2
                            font.bold: true
                            color: (!SettingsService.musicPlayer || SettingsService.musicPlayer === "" || SettingsService.musicPlayer === "none") ? Theme.bg : Theme.fg
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            enabled: (!SettingsService.musicPlayer || SettingsService.musicPlayer === "" || SettingsService.musicPlayer === "none")
                            onClicked: {
                                AppState.pendingSettingsTab = 4;
                                AppState.openWidget("minflair_settings");
                            }
                        }

                    }

                    Item {
                        Layout.fillWidth: true
                    }

                }

                TypewriterText {
                    text: MprisService.activePlayer ? (MprisService.activePlayer.trackTitle || "Not Playing") : "No Music"
                    customSize: Constants.sizeMd
                    font.weight: Font.Bold
                    color: Theme.fg
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                TypewriterText {
                    text: MprisService.activePlayer ? (MprisService.activePlayer.trackArtist || "Unknown Artist") : ((!SettingsService.musicPlayer || SettingsService.musicPlayer === "" || SettingsService.musicPlayer === "none") ? "Click below to configure" : "Open a music player to get started")
                    customSize: Constants.sizeSm
                    color: Theme.accentComplementary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                MusicProgressBar {
                    isVisibleOnScreen: root.isVisibleOnScreen
                }

                // CONTROLS
                MusicPlayerControls {
                    currentLoopState: {
                        if (!MprisService.activePlayer || !MprisService.activePlayer.loopSupported)
                            return 0;

                        return MprisService.activePlayer.loopState;
                    }
                    isShuffleActive: {
                        if (!MprisService.activePlayer || !MprisService.activePlayer.shuffleSupported)
                            return false;

                        return MprisService.activePlayer.shuffle;
                    }
                }

                // CAVA VISUALIZER BOTTOM
                MusicCavaBars {
                    cavaData: root.cavaData
                }

            }

        }

    }

}
