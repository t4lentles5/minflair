import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    property bool inlineProfile: false
    readonly property int coverHeight: Constants.size5Xl * 2 + Constants.sizeXs
    readonly property date now: SystemInfoService.currentTime
    readonly property string displayName: GithubService.username || Quickshell.env("USER")
    readonly property string coverUrl: WallpaperManager.currentWallpaperPath ? "file://" + WallpaperManager.currentWallpaperPath.split("/").map(encodeURIComponent).join("/") : ""

    function openSelector() {
        AppState.closeWidget("dashboard");
        AppState.openWidget("wallpaper");
    }

    implicitWidth: 378
    implicitHeight: inlineProfile ? coverHeight + Constants.sizeXs + details.height : details.y + details.height

    Rectangle {
        id: cover

        width: parent.width
        height: root.coverHeight + (root.inlineProfile ? Math.max(0, root.height - root.implicitHeight) : 0)
        radius: Constants.panelCardRadius
        color: Theme.bgSecondary
        layer.enabled: true

        Item {
            anchors.fill: parent
            scale: coverHover.hovered ? 1.03 : 1

            Image {
                id: previous

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 900
            }

            Image {
                id: wallpaper

                anchors.fill: parent
                source: root.coverUrl
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 900
                asynchronous: true
                onStatusChanged: {
                    if (status === Image.Ready)
                        fade.restart();
                    else if (status === Image.Loading)
                        fade.stop();
                    else if (status === Image.Error || status === Image.Null)
                        previous.source = "";
                }

                NumberAnimation on opacity {
                    id: fade

                    running: false
                    from: 0
                    to: 1
                    duration: Constants.animNormal
                    onFinished: previous.source = wallpaper.source
                }

            }

            Behavior on scale {
                NumberAnimation {
                    duration: Constants.animNormal
                    easing.type: Easing.OutCubic
                }

            }

        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: Constants.size4Xl

            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.alpha(Theme.bg, 0)
                }

                GradientStop {
                    position: 1
                    color: Qt.alpha(Theme.bg, Theme.isDark ? Constants.secondaryTextOpacity : 1 - Constants.secondaryTextOpacity)
                }

            }

        }

        Rectangle {
            anchors.fill: parent
            radius: cover.radius
            color: Qt.alpha(Theme.bg, 0)
            border.width: Constants.hairline
            border.color: Theme.border
            antialiasing: true
        }

        HoverHandler {
            id: coverHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: root.openSelector()
        }

        layer.effect: MultiEffect {
            maskEnabled: true
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1

            maskSource: ShaderEffectSource {
                smooth: true
                visible: false
                hideSource: true

                sourceItem: Rectangle {
                    width: cover.width
                    height: cover.height
                    radius: cover.radius
                    antialiasing: true
                    color: Theme.white
                }

            }

        }

    }

    RowLayout {
        id: details

        y: root.inlineProfile ? cover.height + Constants.sizeXs : avatarWrapper.y + avatarWrapper.height + Constants.sizeXs
        height: root.inlineProfile ? Math.max(implicitHeight, avatarWrapper.height) : implicitHeight
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.inlineProfile ? avatarWrapper.x + avatarWrapper.width + Constants.sizeSm : Constants.sizeLg
        anchors.rightMargin: Constants.sizeLg
        spacing: Constants.sizeMd

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Constants.size2Xs

            ThemedText {
                Layout.fillWidth: true
                text: root.displayName
                font.bold: true
                customSize: Constants.sizeLg
                elide: Text.ElideRight
            }

            ThemedText {
                Layout.fillWidth: true
                visible: text.length > 0
                text: GithubService.bio
                elide: Text.ElideRight
            }

            ThemedText {
                Layout.fillWidth: true
                text: Qt.formatDate(root.now, "dddd, d MMMM")
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                elide: Text.ElideRight
            }

        }

        RowLayout {
            visible: DashboardWeather.temperature !== ""
            spacing: Constants.sizeXs

            Item {
                visible: DashboardWeather.icon !== ""
                implicitWidth: weatherMask.implicitWidth
                implicitHeight: weatherMask.implicitHeight

                SvgIcon {
                    id: weatherMask

                    visible: false
                    layer.enabled: true
                    icon: DashboardWeather.icon
                    flat: true
                    iconSize: Constants.size3Xl
                    useOriginalColors: true
                }

                Item {
                    anchors.fill: parent
                    clip: true
                    layer.enabled: true

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width * Math.SQRT2
                        height: width
                        rotation: -45

                        gradient: Gradient {
                            GradientStop {
                                position: 0
                                color: Theme.accent
                            }

                            GradientStop {
                                position: 1
                                color: Theme.accentComplementary
                            }

                        }

                    }

                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: weatherMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1
                    }

                }

            }

            ColumnLayout {
                spacing: Constants.size3Xs

                ThemedText {
                    Layout.alignment: Qt.AlignRight
                    text: DashboardWeather.temperature
                    font.bold: true
                    customSize: Constants.sizeLg
                }

                ThemedText {
                    Layout.alignment: Qt.AlignRight
                    Layout.maximumWidth: Math.floor(root.width * 0.28)
                    elide: Text.ElideRight
                    text: DashboardWeather.city
                    color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
                }

            }

            TapHandler {
                onTapped: Qt.openUrlExternally("https://open-meteo.com/")
            }

            HoverHandler {
                id: weatherHover

                cursorShape: Qt.PointingHandCursor
            }

            ThemedTooltip {
                visible: weatherHover.hovered
                text: "Weather by Open-Meteo ↗"
            }

        }

    }

    Item {
        id: avatarWrapper

        x: Constants.sizeLg
        y: root.inlineProfile ? details.y + (details.height - height) / 2 : cover.height - height / 2
        width: 64
        height: width

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            antialiasing: true
            scale: avatarHover.hovered ? 1.06 : 1

            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Theme.accent
                }

                GradientStop {
                    position: 1
                    color: Theme.accentComplementary
                }

            }

            Behavior on scale {
                NumberAnimation {
                    duration: Constants.animFast
                    easing.type: Easing.OutQuad
                }

            }

        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: width / 2
            antialiasing: true
            color: Theme.opaqueBg
        }

        ThemedText {
            anchors.centerIn: parent
            text: root.displayName.charAt(0).toUpperCase()
            customSize: Constants.size2Xl
            font.bold: true
            visible: avatar.status !== Image.Ready
        }

        Image {
            id: avatar

            anchors.fill: parent
            anchors.margins: 4
            source: GithubService.avatarUrl || ("file://" + Quickshell.env("HOME") + "/.face")
            sourceSize: Qt.size(width * 2, height * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            mipmap: true
            antialiasing: true
            cache: false
            visible: false
        }

        Rectangle {
            id: avatarMask

            width: avatar.width
            height: avatar.height
            radius: width / 2
            antialiasing: true
            color: Theme.white
            visible: false
        }

        MultiEffect {
            anchors.fill: avatar
            source: avatar
            visible: avatar.status === Image.Ready
            maskEnabled: true
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1

            maskSource: ShaderEffectSource {
                sourceItem: avatarMask
                visible: false
                hideSource: true
                smooth: true
            }

        }

        HoverHandler {
            id: avatarHover
        }

    }

}
