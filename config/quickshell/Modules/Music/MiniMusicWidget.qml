import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Music.Components

Item {
    id: root

    property var widget: null
    readonly property bool needsPlayer: !SettingsService.musicPlayer || SettingsService.musicPlayer === "none"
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
                    sourceSize: MprisService.musicCoverSourceSize
                    fillMode: Image.PreserveAspectCrop
                    autoTransform: true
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

                Rectangle {
                    anchors.fill: parent
                    radius: Constants.sizeLg
                    color: Qt.alpha(Theme.bg, 0)
                    border.width: Constants.hairline
                    border.color: Theme.border
                }

            }

            // METADATA
            ColumnLayout {
                id: metadataColumn

                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: Constants.size2Xs

                MusicPlayerPicker {
                    Layout.fillWidth: true
                    Layout.bottomMargin: Constants.size2Xs
                    configured: !root.needsPlayer
                    onScreen: root.isVisibleOnScreen
                }

                Item {
                    id: titleViewport

                    readonly property real overflow: Math.max(0, title.implicitWidth - width)
                    readonly property bool scrolling: overflow > 0 && width > 0 && root.isVisibleOnScreen && visible && Constants.durationFactor > 0

                    function resetScroll() {
                        scroll.stop();
                        title.x = 0;
                        if (scrolling)
                            scroll.start();

                    }

                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    implicitHeight: title.implicitHeight
                    clip: true
                    onOverflowChanged: resetScroll()
                    onScrollingChanged: resetScroll()

                    ThemedText {
                        id: title

                        width: Constants.durationFactor > 0 ? implicitWidth : titleViewport.width
                        elide: Text.ElideRight
                        text: MprisService.activePlayer ? (MprisService.activePlayer.trackTitle || "Not Playing") : "No Music"
                        textFormat: Text.PlainText
                        customSize: Constants.sizeLg
                        font.bold: true
                        onTextChanged: titleViewport.resetScroll()
                    }

                    SequentialAnimation {
                        id: scroll

                        readonly property int travelTime: Math.round(titleViewport.overflow / Constants.size3Xl * 1000 * Constants.durationFactor)

                        loops: Animation.Infinite

                        PauseAnimation {
                            duration: Constants.animExpressive * 3
                        }

                        NumberAnimation {
                            target: title
                            property: "x"
                            to: -titleViewport.overflow
                            duration: scroll.travelTime
                        }

                        PauseAnimation {
                            duration: Constants.animExpressive * 2
                        }

                        NumberAnimation {
                            target: title
                            property: "x"
                            to: 0
                            duration: scroll.travelTime
                        }

                    }

                }

                TypewriterText {
                    text: MprisService.activePlayer ? (MprisService.activePlayer.trackArtist || "Unknown Artist") : (root.needsPlayer ? "Select a player above" : "Open a music player to get started")
                    customSize: Constants.sizeSm
                    color: Qt.tint(Theme.fg, Qt.alpha(Theme.accentComplementary, Constants.secondaryTextOpacity))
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

            }

        }

    }

}
