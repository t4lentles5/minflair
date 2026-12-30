import QtQuick
import "Components"
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Core.Components
import qs.Core.Services

DesktopWidgetWindow {
    id: root

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: AppState.editingDesktop ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { item: AppState.editingDesktop ? canvas : null }
    clockItem: clock

    signal fullyClosed()

    property real progress: 0
    property bool initialized: false
    readonly property real panelProgress: Math.max(0, (progress - 0.08) / 0.92)

    // Give the asynchronous wallpaper a chance to load before fading in.
    Timer {
        id: previewWait
        interval: Constants.animFast
        onTriggered: root.transition(true)
    }

    function transition(opening) {
        previewWait.stop();
        motion.stop();
        if (opening) {
            // Reopening during the exit starts with the last saved settings.
            clockEnabled = SettingsService.desktopClockEnabled;
            draft = SettingsService.desktopClockPositions[screen?.name];
            appearance = SettingsService.desktopClockAppearance;
            selected = clockEnabled;
            canvas.forceActiveFocus();
        }
        const target = opening ? 1 : 0;
        const duration = opening ? Constants.animSlow : Constants.animNormal;
        if (!duration || progress === target) {
            progress = target;
            if (!opening)
                fullyClosed();
            return;
        }
        motion.to = target;
        motion.duration = Math.round(duration * Math.abs(target - progress));
        motion.start();
    }

    NumberAnimation {
        id: motion
        target: root
        property: "progress"
        easing.type: Easing.InOutSine
        onFinished: {
            if (!AppState.editingDesktop)
                root.fullyClosed();
        }
    }

    Connections {
        target: AppState
        function onEditingDesktopChanged() {
            if (root.initialized)
                root.transition(AppState.editingDesktop);
        }
    }

    Component.onCompleted: {
        if (CompositorService.isHyprland) {
            const name = Hyprland.focusedMonitor?.name;
            screen = Quickshell.screens.find(output => output.name === name) ?? Quickshell.screens[0];
        }
        initialized = true;
        if (AppState.editingDesktop && Constants.animFast > 0 && wallpaper.status === Image.Loading)
            previewWait.start();
        else
            transition(AppState.editingDesktop);
    }

    property bool clockEnabled: SettingsService.desktopClockEnabled
    property var draft: SettingsService.desktopClockPositions[screen?.name]
    property bool selected: clockEnabled
    property bool resizing: false
    property var appearance: SettingsService.desktopClockAppearance

    Binding {
        target: SystemInfoService
        property: "previewClockSeconds"
        value: root.clockEnabled && clock.showSeconds
    }

    function updateAppearance(key, value) {
        const next = Object.assign({}, appearance);
        next[key] = value;
        appearance = next;
    }

    function save() {
        canvas.forceActiveFocus();
        const positions = Object.assign({}, SettingsService.desktopClockPositions);
        if (draft)
            positions[clock.output] = draft;
        else
            delete positions[clock.output];
        SettingsService.desktopClockPositions = positions;
        SettingsService.desktopClockAppearance = appearance;
        SettingsService.desktopClockEnabled = clockEnabled;
        AppState.editingDesktop = false;
    }

    function moveClock(x, y, free) {
        const left = clock.coordinate(x, clock.columns, free);
        const top = clock.coordinate(y, clock.rows, free);
        draft = {
            x: (left - clock.margin) / Math.max(1, clock.travelX),
            y: (top - clock.topInset) / Math.max(1, clock.travelY),
            size: draft?.size,
            free: free
        };
    }

    function adjacent(value, stops, direction) {
        const index = stops.indexOf(clock.coordinate(value, stops, false));
        return stops[Math.max(0, Math.min(stops.length - 1, index + direction))];
    }

    // Keep the preview below the overlay so the compositor can blur it during edits.
    PanelWindow {
        screen: root.screen
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "quickshell"
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        focusable: false
        mask: Region {}
        color: Qt.alpha(Theme.bg, 0)
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // Fade the complete preview once, including the margins of fitted wallpapers.
        Rectangle {
            anchors.fill: parent
            color: Theme.opaqueBg
            opacity: Math.min(1, root.progress * 1.35)
            layer.enabled: opacity > 0 && opacity < 1

            WallpaperStill {
                id: wallpaper
                anchors.fill: parent
                resolution: Math.ceil(width)
                onStatusChanged: {
                    if (previewWait.running && status !== Image.Loading)
                        root.transition(true);
                }
            }
        }
    }

    Item {
        id: canvas
        anchors.fill: parent
        focus: true
        enabled: AppState.editingDesktop
        Keys.onPressed: event => {
            if (options.choosingOption)
                return;
            if (event.key === Qt.Key_Escape) {
                AppState.editingDesktop = false;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (!root.clockEnabled && !SettingsService.desktopClockEnabled)
                    picker.picked("clock");
                else
                    root.save();
            } else if (root.selected && root.clockEnabled && !root.resizing) {
                const free = !!(event.modifiers & Qt.ShiftModifier);
                const dx = Number(event.key === Qt.Key_Right) - Number(event.key === Qt.Key_Left);
                const dy = Number(event.key === Qt.Key_Down) - Number(event.key === Qt.Key_Up);
                if (dx || dy)
                    root.moveClock(free ? clock.x + dx : root.adjacent(clock.x, clock.columns, dx),
                        free ? clock.y + dy : root.adjacent(clock.y, clock.rows, dy), free);
            }
        }

        Canvas {
            anchors.fill: parent
            opacity: root.panelProgress * (root.clockEnabled ? 1 : 0.35)
            // All selectable snap distances are multiples of the fixed dot spacing.
            readonly property int step: clock.margin
            readonly property int firstRow: clock.topInset % step || step
            property color dot: Qt.alpha(Theme.fg, 0.48)
            onFirstRowChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onDotChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.fillStyle = dot;
                const spacing = step;
                for (let x = spacing; x < width; x += spacing)
                    for (let y = firstRow; y < height; y += spacing)
                        ctx.fillRect(x - 1, y - 1, 2, 2);
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.selected = false
        }

        Rectangle {
            visible: dragArea.pressed
            anchors.centerIn: parent
            width: 1
            height: parent.height
            color: Theme.accent
        }

        Rectangle {
            visible: dragArea.pressed
            anchors.centerIn: parent
            width: parent.width
            height: 1
            color: Theme.accent
        }

        DesktopClock {
            id: clock

            output: root.screen?.name ?? ""
            visible: root.clockEnabled
            opacity: Math.max(0, (root.progress - 0.3) / 0.7)
            position: root.draft
            appearance: root.appearance
            border.width: root.selected ? 2 : 0
            border.color: Theme.accent

            MouseArea {
                id: dragArea
                anchors.fill: parent
                preventStealing: true
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                property point grab
                onPressed: mouse => {
                    root.selected = true;
                    grab = Qt.point(mouse.x, mouse.y);
                }
                onPositionChanged: mouse => {
                    if (!pressed)
                        return;
                    const p = mapToItem(canvas, mouse.x, mouse.y);
                    root.moveClock(p.x - grab.x, p.y - grab.y, mouse.modifiers & Qt.ShiftModifier);
                }
            }
        }

        Repeater {
            model: 4

            MouseArea {
                id: handle

                required property int index
                readonly property bool leftSide: index % 2 === 0
                readonly property bool topSide: index < 2
                property point start
                property rect frame
                visible: root.clockEnabled && root.selected && !dragArea.pressed
                opacity: clock.opacity
                width: Constants.size2Xl
                height: width
                x: clock.x + (leftSide ? 0 : clock.width) - width / 2
                y: clock.y + (topSide ? 0 : clock.height) - height / 2
                cursorShape: leftSide === topSide ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                hoverEnabled: true
                preventStealing: true

                onPressed: mouse => {
                    start = mapToItem(canvas, mouse.x, mouse.y);
                    frame = Qt.rect(clock.x, clock.y, clock.width, clock.height);
                    root.resizing = true;
                }
                onReleased: root.resizing = false
                onCanceled: root.resizing = false
                onPositionChanged: mouse => {
                    if (!pressed)
                        return;
                    const point = mapToItem(canvas, mouse.x, mouse.y);
                    const dx = (point.x - start.x) * (leftSide ? -1 : 1);
                    const dy = (point.y - start.y) * (topSide ? -1 : 1);
                    const w = frame.width;
                    const h = frame.height;
                    // Project the pointer displacement onto the original diagonal.
                    const factor = 1 + (dx * w + dy * h) / (w * w + h * h);
                    const maxWidth = leftSide ? frame.x + w - clock.margin : canvas.width - clock.margin - frame.x;
                    const maxHeight = topSide ? frame.y + h - clock.topInset : canvas.height - clock.margin - frame.y;
                    const minFactor = Math.min(1, Math.max(Constants.size5Xl / w, Constants.size3Xl / h));
                    const ratio = Math.min(maxWidth / w, maxHeight / h, Math.max(minFactor, factor));
                    const size = { width: Math.round(w * ratio), height: Math.round(h * ratio) };
                    const left = frame.x + (leftSide ? w - size.width : 0);
                    const top = frame.y + (topSide ? h - size.height : 0);
                    // Normalize against the new travel, before the clock bindings update.
                    root.draft = {
                        x: (left - clock.margin) / Math.max(1, clock.availableWidth - size.width),
                        y: (top - clock.topInset) / Math.max(1, clock.availableHeight - size.height),
                        size: size,
                        free: true
                    };
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: handle.containsMouse || handle.pressed ? Constants.sizeSm : Constants.sizeXs
                    height: width
                    radius: width / 2
                    color: Theme.accent
                    border.color: Theme.opaqueBg
                    border.width: Constants.hairline
                }
            }
        }

        WidgetPicker {
            id: picker

            entries: [{ key: "clock", label: "Clock", icon: "clock", active: root.clockEnabled }]
            visible: !root.selected
            opacity: root.panelProgress
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Constants.size2Xl - (1 - root.panelProgress) * Constants.sizeLg
            onPicked: key => {
                if (key === "clock") {
                    root.clockEnabled = true;
                    root.selected = true;
                    canvas.forceActiveFocus();
                }
            }
            onRemoved: key => {
                if (key === "clock")
                    root.clockEnabled = false;
            }
            onCanceled: AppState.editingDesktop = false
            onAccepted: root.save()
        }

        ClockAppearancePanel {
            id: options

            targetClock: clock
            visible: root.selected && !dragArea.pressed && !root.resizing
            opacity: root.panelProgress
            readonly property bool onRight: clock.x + clock.width / 2 < canvas.width / 2
            readonly property real slide: (1 - root.panelProgress) * Constants.sizeLg
            scale: Math.min(1, (canvas.height - 2 * Constants.sizeLg) / height, (canvas.width - 2 * Constants.sizeLg) / width)
            transformOrigin: Item.Center
            readonly property real inset: Constants.sizeLg - width * (1 - scale) / 2
            x: onRight ? canvas.width - width - inset + slide : inset - slide
            y: Math.round((canvas.height - height) / 2)
            onEdited: (key, value) => root.updateAppearance(key, value)
            onLayoutPicked: settings => {
                root.appearance = Object.assign({}, root.appearance, settings);
                root.selected = true;
                canvas.forceActiveFocus();
            }
            onBrowseWidgets: {
                canvas.forceActiveFocus();
                root.selected = false;
            }
            onRemoveClock: {
                canvas.forceActiveFocus();
                root.selected = false;
                picker.removed("clock");
            }
            onResetRequested: {
                canvas.forceActiveFocus();
                root.draft = null;
                root.appearance = {};
            }
            onCanceled: AppState.editingDesktop = false
            onAccepted: root.save()
        }
    }
}
