import QtQuick
import qs.Core

Rectangle {
    id: root

    readonly property int entryDuration: Math.round(700 * Constants.durationFactor)
    readonly property color surfaceColor: Qt.alpha(Theme.opaqueBg, 0.68)
    readonly property alias wallpaperHost: background.wallpaperHost
    required property var controller
    property bool active: false
    required property real exitProgress
    property real entryProgress: 0
    property bool firstFrame: false
    readonly property bool entryReady: firstFrame && controller.sessionSecure && !background.loading
    property bool waitingForExitFrame: false

    signal exitFramePresented()

    function wake() {
        active = true;
        idle.restart();
    }

    onEntryReadyChanged: {
        if (entryReady && entryFallback.running)
            entry.start();

    }
    Component.onCompleted: {
        if (!root.entryDuration)
            entryProgress = 1;
        else if (entryReady)
            entry.start();
        else
            entryFallback.start();
    }
    color: Theme.opaqueBg

    Connections {
        function onFrameSwapped() {
            root.firstFrame = true;
            if (root.waitingForExitFrame) {
                root.waitingForExitFrame = false;
                root.exitFramePresented();
            }
        }

        target: root.Window.window
        enabled: !root.firstFrame || root.waitingForExitFrame
    }

    // Never keep the clock hidden because of a slow wallpaper or display.
    Timer {
        id: entryFallback

        interval: Constants.animNormal
        onTriggered: entry.start()
    }

    NumberAnimation {
        id: entry

        target: root
        property: "entryProgress"
        onStarted: entryFallback.stop()
        to: 1
        duration: root.entryDuration
        easing.type: Easing.InOutSine
    }

    Timer {
        id: idle

        interval: 12000
        onTriggered: {
            if (root.controller.authenticating) {
                restart();
                return ;
            }
            root.active = false;
            auth.clear();
        }
    }

    HoverHandler {
        property bool initialized: false
        property point lastPosition

        onPointChanged: {
            // Qt also sends hover updates when items animate under a stationary pointer.
            if (point.scenePosition.x === lastPosition.x && point.scenePosition.y === lastPosition.y)
                return ;

            lastPosition = point.scenePosition;
            if (initialized)
                root.wake();

            initialized = true;
        }
    }

    TapHandler {
        onPressedChanged: {
            if (pressed)
                root.wake();

        }
    }

    Background {
        id: background

        anchors.fill: parent
        active: root.active
        entryProgress: root.entryProgress
        exitProgress: root.exitProgress
        opacity: root.entryProgress
    }

    Item {
        anchors.fill: parent
        enabled: !root.controller.unlocking
        opacity: root.entryProgress * (1 - root.exitProgress)

        LockControls {
            id: controls

            surfaceColor: root.surfaceColor
            z: 1
            anchors.fill: parent
            anchors.margins: Constants.size2Xl
            active: root.active
        }

        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root.active ? 0 : (auth.height + spacing - clockGroup.musicHeight) * scale / 2
            spacing: Constants.size2Xl
            scale: Math.min(1, (parent.width - Constants.size5Xl) / width, Math.max(0, parent.height - Constants.size5Xl * 4) / height)

            ClockGroup {
                id: clockGroup

                inputWidth: auth.width
                active: root.active
                anchors.horizontalCenter: parent.horizontalCenter
            }

            AuthBox {
                id: auth

                surfaceColor: root.surfaceColor
                anchors.horizontalCenter: parent.horizontalCenter
                width: Constants.size5Xl * 6
                opacity: root.active ? 1 : 0
                capsLockActive: root.controller.capsLockActive
                authFailed: root.controller.authFailed
                authenticating: root.controller.authenticating
                onActivity: {
                    controls.menuOpen = false;
                    root.wake();
                }
                onDismissError: {
                    controls.menuOpen = false;
                    root.controller.authFailed = false;
                }
                onSubmitPassword: (password) => {
                    return root.controller.submitPassword(password);
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Constants.animNormal
                    }

                }

            }

            Behavior on anchors.verticalCenterOffset {
                NumberAnimation {
                    duration: Constants.animSlow
                    easing.type: Easing.OutCubic
                }

            }

        }

        transform: Translate {
            y: Constants.sizeXl * (1 - root.entryProgress - root.exitProgress)
        }

    }

}
