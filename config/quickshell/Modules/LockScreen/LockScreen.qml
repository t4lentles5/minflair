import "./Components"
import QtQuick
import Quickshell.Wayland
import qs.Core

Item {
    id: root

    readonly property bool sessionLocked: lockManager.locked || lockManager.secure
    property var surfaces: []

    function wallpaperHostFor(screen) {
        if (!lockManager.locked || !screen)
            return null;

        return surfaces.find(surface => surface?.screen?.name === screen.name)?.host ?? null;
    }

    property real exitProgress: 0
    property int pendingFrames: 0

    // All monitors finish the same transition before releasing the session.
    SequentialAnimation {
        id: exitAnimation
        NumberAnimation {
            target: root
            property: "exitProgress"
            to: 1
            duration: Constants.animSlow
            easing.type: Easing.InOutCubic
        }
        ScriptAction {
            script: {
                if (root.pendingFrames > 0 && Constants.animSlow > 0)
                    frameTimeout.start();
                else
                    lockManager.locked = false;
            }
        }
    }

    // A sleeping or disconnected monitor may never present another frame.
    Timer {
        id: frameTimeout
        interval: Constants.lockFrameTimeout
        onTriggered: lockManager.locked = false
    }

    function lockSession() {
        if (lockManager.locked)
            return ;

        ipcController.reset();
        pendingFrames = 0;
        exitProgress = 0;
        lockManager.locked = true;
    }

    LockScreenIpcController {
        id: ipcController

        sessionSecure: lockManager.secure
        onUnlockingChanged: if (unlocking && lockManager.locked) exitAnimation.start()
        onLockRequested: root.lockSession()
        onToggleLockRequested: {
            if (!lockManager.locked)
                root.lockSession();
            else
                ipcController.unlocking = true;
        }
        onUnlockRequested: if (lockManager.locked) ipcController.unlocking = true
    }

    WlSessionLock {
        id: lockManager

        WlSessionLockSurface {
            id: surface

            readonly property alias host: content.wallpaperHost
            Component.onCompleted: root.surfaces = [...root.surfaces, surface]
            Component.onDestruction: root.surfaces = root.surfaces.filter(item => item !== surface)

            LockContent {
                id: content
                anchors.fill: parent
                controller: ipcController
                exitProgress: root.exitProgress
                onExitProgressChanged: {
                    if (exitProgress === 1) {
                        root.pendingFrames++;
                        waitingForExitFrame = true;
                    }
                }
                onExitFramePresented: {
                    root.pendingFrames--;
                    if (root.pendingFrames === 0) {
                        frameTimeout.stop();
                        lockManager.locked = false;
                    }
                }
            }
        }
    }
}
