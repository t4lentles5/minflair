import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import qs.Core.Components

ColumnLayout {
    id: root

    required property var notice
    readonly property bool isInstallation: notice?.kind === "install"
    readonly property var notes: notice?.notes ?? []
    property int pageIndex: 0
    readonly property var pages: isInstallation ? [
        {
            title: "Your desktop is ready",
            description: "Thanks for installing Minflair. Take a quick tour to find your apps, personalize your desktop, and discover where to look up shortcuts when you need them."
        },
        {
            title: "Get around your desktop",
            shortcuts: [
                { title: "Open the app launcher", description: "Find and launch apps by name.", keys: ["Super", isNiri ? "D" : "A"] },
                { title: "Open a terminal", description: "Run commands in Kitty.", keys: ["Super", isNiri ? "T" : "Enter"] }
            ]
        },
        {
            title: "Make it yours",
            shortcuts: [
                { title: "Open Minflair Settings", description: "Customize the bar, theme, and desktop behavior.", keys: ["Super", "S"] },
                { title: "Change your wallpaper", description: "Browse wallpapers and choose a matching palette.", keys: ["Ctrl", "Alt", "W"] }
            ]
        },
        {
            title: "Keep the shortcuts handy",
            description: "Use the shortcuts guide to look up bindings for workspaces, windows, and Minflair tools.",
            shortcuts: [
                { title: "Open the shortcuts guide", keys: isNiri ? ["Super", "Alt", "K"] : ["Super", "K"] }
            ]
        }
    ] : []
    readonly property var currentPage: pages[pageIndex] ?? null
    readonly property bool isWelcomePage: isInstallation && pageIndex === 0
    readonly property bool hasNextPage: pageIndex + 1 < pages.length
    readonly property bool showSupport: !hasNextPage
        && (notice?.kind === "update" || (isInstallation && notice?.showSupport === true))
    readonly property int preferredWidth: 568
    readonly property int preferredHeight: Math.min(656,
        Math.ceil(cards.implicitHeight + actions.implicitHeight + spacing + 2 * windowPadding))

    property int windowPadding: 16
    property color surface: "#030107"
    property color foreground: "#d1d1d1"
    property color accent: "#a77ef5"
    property color accentComplementary: "#f57eb6"
    property string fontFamily: "Geist"
    property real fontScale: 1
    property bool presented: false
    property bool animationsEnabled: true
    property real durationFactor: 1
    property bool isNiri: true
    readonly property color cardFill: tint(foreground, 0.045)
    readonly property color cardStroke: tint(foreground, 0.11)

    signal dismissed()

    spacing: 16

    onNoticeChanged: pageIndex = 0

    function movePage(offset) {
        pageIndex = Math.max(0, Math.min(pageIndex + offset, pages.length - 1));
        if (scroll.contentItem)
            scroll.contentItem.contentY = 0;
    }

    function tint(color, opacity) {
        return Qt.rgba(color.r, color.g, color.b, opacity);
    }

    function contrastText(color) {
        const lightness = 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b;
        return lightness > 0.55 ? "#100d16" : "#ffffff";
    }

    Shortcut {
        enabled: root.presented
        sequence: "Escape"
        onActivated: root.dismissed()
    }

    component NoticeText: ThemedText {
        Layout.fillWidth: true
        customSize: 14
        font.family: root.fontFamily
        fontScale: root.fontScale
        color: root.foreground
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
    }

    component NoticeCard: Card {
        Layout.fillWidth: true
        cardRadius: 14
        backgroundColor: root.cardFill
        borderColor: root.cardStroke
        colorAnimationDuration: Math.round(150 * root.durationFactor)
    }

    component OrbitDot: Item {
        id: track

        required property int diameter
        required property real startAngle
        required property int period
        required property color dotColor
        required property real orbitTime
        required property bool moving
        property int dotSize: 6
        property bool clockwise: true

        anchors.centerIn: parent
        width: diameter
        height: width
        rotation: startAngle + (clockwise ? 360 : -360) * (orbitTime % period) / period

        Canvas {
            property color trailColor: track.dotColor

            anchors.fill: parent
            anchors.margins: -track.dotSize
            visible: track.moving
            onTrailColorChanged: requestPaint()
            onVisibleChanged: {
                if (visible)
                    requestPaint();
            }
            onPaint: {
                const ctx = getContext("2d");
                const segments = 12;
                const sweep = (track.clockwise ? -1 : 1) * Math.PI / 5;
                ctx.clearRect(0, 0, width, height);
                for (let segment = 0; segment < segments; ++segment) {
                    const progress = (segment + 1) / segments;
                    ctx.beginPath();
                    ctx.strokeStyle = root.tint(trailColor, 0.55 * progress * progress);
                    ctx.lineWidth = track.dotSize * (0.15 + 0.25 * progress);
                    ctx.arc(width / 2, height / 2, track.diameter / 2,
                        sweep * (1 - segment / segments), sweep * (1 - progress), !track.clockwise);
                    ctx.stroke();
                }
            }
        }

        Rectangle {
            id: dot

            x: track.width - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: track.dotSize
            height: width
            radius: width / 2
            color: track.dotColor
        }

        Rectangle {
            anchors.centerIn: dot
            width: dot.width + 6
            height: width
            radius: width / 2
            color: root.tint(track.dotColor, 0.16)
            visible: track.moving
            z: -1
        }
    }

    component NoticeButton: Button {
        id: button

        property bool primary: false
        property string iconPath: ""
        property color iconColor: root.tint(root.foreground, 0.78)
        readonly property bool compact: iconPath !== ""
        readonly property int iconSize: Math.round(15 * root.fontScale)

        font.family: root.fontFamily
        font.pixelSize: Math.round((compact ? 12 : 13) * root.fontScale)
        font.weight: Font.DemiBold
        opacity: enabled ? 1 : 0.5
        horizontalPadding: compact ? 10 : 17
        verticalPadding: compact ? 6 : 10

        HoverHandler {
            cursorShape: button.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        contentItem: RowLayout {
            spacing: 6

            Item {
                visible: button.compact
                Layout.preferredWidth: button.iconSize
                Layout.preferredHeight: button.iconSize

                Shape {
                    width: 24
                    height: 24
                    scale: parent.width / width
                    transformOrigin: Item.TopLeft
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: button.iconColor
                        strokeWidth: 2
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin

                        PathSvg {
                            path: button.iconPath
                        }
                    }
                }
            }

            Text {
                id: label

                Layout.fillWidth: true
                text: button.text
                font: button.font
                color: button.primary ? root.contrastText(root.accent) : root.foreground
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        background: Rectangle {
            radius: button.compact ? 6 : height / 2
            implicitHeight: button.compact ? 30 : 40
            color: {
                if (button.primary)
                    return button.down ? Qt.darker(root.accent, 1.1) : root.accent;
                return root.tint(root.foreground, button.hovered || button.down ? 0.11 : 0.045);
            }
            border.width: button.visualFocus || (button.primary && button.hovered) ? 2 : 1
            border.color: {
                if (button.visualFocus)
                    return button.primary ? label.color : root.accent;
                return root.tint(root.foreground, button.primary && button.hovered ? 0.32 : (button.compact ? 0.22 : 0.12));
            }
        }
    }

    ScrollView {
        id: scroll

        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: availableWidth
        contentHeight: cards.implicitHeight
        clip: true

        ColumnLayout {
            id: cards

            width: scroll.availableWidth
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: hero.implicitHeight + 28
                radius: 20
                border.color: root.tint(root.accent, 0.24)
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: root.tint(root.accent, 0.11) }
                    GradientStop { position: 1; color: root.tint(root.accentComplementary, 0.21) }
                }

                RowLayout {
                    id: hero

                    anchors.fill: parent
                    anchors.margins: 20
                    anchors.topMargin: 14
                    anchors.bottomMargin: 14
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            implicitWidth: versionLabel.implicitWidth + 20
                            implicitHeight: versionLabel.implicitHeight + 10
                            radius: height / 2
                            color: root.tint(root.surface, 0.55)
                            border.color: root.tint(root.accent, 0.34)

                            NoticeText {
                                id: versionLabel

                                anchors.centerIn: parent
                                text: root.notice ? "Version " + root.notice.version : ""
                                customSize: 12
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.4
                            }
                        }

                        NoticeText {
                            text: root.isInstallation ? "Welcome to Minflair" : "Minflair updated"
                            customSize: 32
                            font.weight: Font.Bold
                        }
                    }

                    Item {
                        id: emblem

                        readonly property var ringDiameters: [82, 116]
                        property real orbitTime: 0

                        Layout.preferredWidth: 130
                        Layout.preferredHeight: 116
                        Layout.alignment: Qt.AlignVCenter
                        visible: root.width >= 360
                        scale: root.presented ? 1 : 0.85
                        opacity: root.presented ? 1 : 0

                        FrameAnimation {
                            id: orbitClock

                            running: root.presented && emblem.visible && root.animationsEnabled && root.durationFactor > 0
                            onTriggered: emblem.orbitTime += 1000 * frameTime / root.durationFactor
                        }

                        Behavior on scale {
                            enabled: root.animationsEnabled
                            NumberAnimation { duration: 330; easing.type: Easing.OutCubic }
                        }

                        Behavior on opacity {
                            enabled: root.animationsEnabled
                            NumberAnimation { duration: 230 }
                        }

                        Repeater {
                            model: emblem.ringDiameters

                            Rectangle {
                                required property int modelData

                                anchors.centerIn: parent
                                width: modelData
                                height: width
                                radius: width / 2
                                color: "transparent"
                                border.color: root.tint(root.accentComplementary, 0.26)
                            }
                        }

                        Loader {
                            anchors.centerIn: parent
                            active: root.presented && emblem.visible
                            sourceComponent: AnimatedMinflair {
                                iconSize: 38
                                iconColor: root.accent
                                fontScale: root.fontScale
                                animationsEnabled: root.animationsEnabled && root.durationFactor > 0
                                durationFactor: root.durationFactor
                                shadowEnabled: false
                            }
                        }

                        OrbitDot {
                            diameter: emblem.ringDiameters[0]
                            startAngle: -48
                            period: 5600
                            dotSize: 7
                            dotColor: root.accentComplementary
                            orbitTime: emblem.orbitTime
                            moving: orbitClock.running
                        }

                        OrbitDot {
                            diameter: emblem.ringDiameters[1]
                            startAngle: 157
                            period: 15400
                            dotSize: 5
                            dotColor: root.accent
                            orbitTime: emblem.orbitTime
                            moving: orbitClock.running
                            clockwise: false
                        }
                    }
                }
            }

            NoticeText {
                visible: root.isInstallation && !root.isWelcomePage
                text: root.isNiri ? "Default shortcuts for Niri" : "Default shortcuts for Hyprland"
                customSize: 16
                font.weight: Font.DemiBold
                Layout.topMargin: 3
                Layout.leftMargin: 4
            }

            NoticeCard {
                visible: root.currentPage !== null
                contentPadding: 14

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 13

                    NoticeText {
                        visible: text !== ""
                        text: root.currentPage?.title ?? ""
                        customSize: 18
                        font.weight: Font.DemiBold
                    }

                    NoticeText {
                        visible: text !== ""
                        text: root.currentPage?.description ?? ""
                        color: root.tint(root.foreground, 0.84)
                    }

                    Repeater {
                        model: root.currentPage?.shortcuts ?? []

                        RowLayout {
                            id: starter

                            required property var modelData

                            Layout.fillWidth: true
                            spacing: 12

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                NoticeText {
                                    text: starter.modelData.title
                                    font.weight: Font.DemiBold
                                }

                                NoticeText {
                                    visible: text !== ""
                                    text: starter.modelData.description ?? ""
                                    customSize: 13
                                    color: root.tint(root.foreground, 0.84)
                                }
                            }

                            RowLayout {
                                spacing: 4

                                Repeater {
                                    model: starter.modelData.keys

                                    Rectangle {
                                        required property string modelData

                                        implicitWidth: keyLabel.implicitWidth + 14
                                        implicitHeight: keyLabel.implicitHeight + 8
                                        radius: 6
                                        color: root.cardFill
                                        border.color: root.cardStroke

                                        NoticeText {
                                            id: keyLabel

                                            anchors.centerIn: parent
                                            text: parent.modelData
                                            customSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            NoticeCard {
                visible: !root.isInstallation && root.notes.length > 0
                contentPadding: 14

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 12

                    NoticeText {
                        text: "What’s new"
                        customSize: 16
                        font.weight: Font.DemiBold
                    }

                    Repeater {
                        model: root.notes

                        ColumnLayout {
                            id: highlight

                            required property var modelData
                            readonly property string description: typeof modelData === "string" ? modelData : modelData.description

                            Layout.fillWidth: true
                            spacing: 3

                            NoticeText {
                                visible: text !== ""
                                text: highlight.modelData.title ?? ""
                                font.weight: Font.DemiBold
                            }

                            NoticeText {
                                text: {
                                    const end = highlight.description.search(/[.!?]\s+[A-Z]/);
                                    return end === -1 ? highlight.description : highlight.description.slice(0, end + 1);
                                }
                                color: root.tint(root.foreground, 0.84)
                            }
                        }
                    }
                }
            }

            NoticeCard {
                visible: root.showSupport
                contentPadding: 12

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8

                    NoticeText {
                        text: "Minflair is free and open source. If you enjoy it, consider supporting its development. ♥"
                        customSize: 13
                        color: root.tint(root.foreground, 0.84)
                    }

                    RowLayout {
                        spacing: 8

                        NoticeButton {
                            text: "Sponsor"
                            iconPath: "M20.8 4.7a5.5 5.5 0 0 0 -7.8 0L12 5.8l-1.1 -1.1a5.5 5.5 0 0 0 -7.8 7.8l8.9 8.9 8.8 -8.9a5.5 5.5 0 0 0 0 -7.8Z"
                            iconColor: "#db61a2"
                            onClicked: Qt.openUrlExternally("https://github.com/sponsors/t4lentles5")
                        }

                        NoticeButton {
                            text: "Star on GitHub"
                            iconPath: "M12 17.75l-6.172 3.245 1.179 -6.873 -5 -4.867 6.9 -1 3.086 -6.253 3.086 6.253 6.9 1 -5 4.867 1.179 6.873Z"
                            onClicked: Qt.openUrlExternally("https://github.com/t4lentles5/minflair")
                        }
                    }
                }
            }

        }
    }

    RowLayout {
        id: actions

        Layout.fillWidth: true
        spacing: 8

        NoticeText {
            visible: root.pages.length > 1
            text: "%1 of %2".arg(root.pageIndex + 1).arg(root.pages.length)
            customSize: 13
            color: root.tint(root.foreground, 0.84)
        }

        Item {
            visible: root.pages.length <= 1
            Layout.fillWidth: true
        }

        NoticeButton {
            visible: root.pages.length > 1 && !root.isWelcomePage
            enabled: root.pageIndex > 0
            text: "Back"
            onClicked: root.movePage(-1)
        }

        NoticeButton {
            primary: true
            visible: root.hasNextPage
            text: root.isWelcomePage ? "Get started" : "Next"
            onClicked: root.movePage(1)
        }

        NoticeButton {
            visible: !root.hasNextPage
            primary: true
            text: root.isInstallation ? "Done" : "Dismiss"
            onClicked: root.dismissed()
        }

    }
}
