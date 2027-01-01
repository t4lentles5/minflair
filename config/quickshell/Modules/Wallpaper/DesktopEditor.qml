import QtQuick
import QtQuick.Layouts
import "Components"
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Settings.Components as Settings

DesktopWidgetWindow {
    id: root

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: AppState.editingDesktop && !optionsWindow.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region { item: AppState.editingDesktop ? canvas : null }
    clockItem: clock
    musicItem: music
    systemItem: systemMonitor
    githubItem: github
    fetchItem: fetch
    weatherItem: weather
    tasksItem: tasks
    widgetPicker: picker

    signal fullyClosed()

    property real progress: 0
    property bool initialized: false
    // Crossfade the complete preview before exposing the separate blur surface.
    readonly property real fadeEnd: useBlur ? 0.8 : 1
    readonly property bool useBlur: CompositorService.isNiri || HyprlandService.shellBlurActive
    blurEnabled: useBlur && progress > fadeEnd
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
            picker.widgetsEnabled = SettingsService.desktopWidgetsEnabled;
            clockEnabled = SettingsService.desktopClockEnabled;
            draft = SettingsService.desktopClockPositions[screen?.name];
            appearance = SettingsService.desktopClockAppearance;
            musicEnabled = SettingsService.desktopMusicEnabled;
            musicDraft = SettingsService.desktopMusicPositions[screen?.name];
            musicAppearance = SettingsService.desktopMusicAppearance;
            systemMonitorEnabled = SettingsService.desktopSystemEnabled;
            systemMonitorDraft = SettingsService.desktopSystemPositions[screen?.name];
            systemMonitorAppearance = SettingsService.desktopSystemAppearance;
            githubEnabled = SettingsService.desktopGithubEnabled;
            githubDraft = SettingsService.desktopGithubPositions[screen?.name];
            githubAppearance = SettingsService.desktopGithubAppearance;
            fetchEnabled = SettingsService.desktopFetchEnabled;
            fetchDraft = SettingsService.desktopFetchPositions[screen?.name];
            fetchAppearance = SettingsService.desktopFetchAppearance;
            weatherEnabled = SettingsService.desktopWeatherEnabled;
            weatherDraft = SettingsService.desktopWeatherPositions[screen?.name];
            weatherAppearance = SettingsService.desktopWeatherAppearance;
            tasksEnabled = SettingsService.desktopTasksEnabled;
            tasksDraft = SettingsService.desktopTasksPositions[screen?.name];
            tasksAppearance = SettingsService.desktopTasksAppearance;
            cavaEnabled = SettingsService.desktopCavaEnabled;
            cavaAppearance = SettingsService.desktopCavaAppearance;
            selected = null;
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
    property bool musicEnabled: SettingsService.desktopMusicEnabled
    property var musicDraft: SettingsService.desktopMusicPositions[screen?.name]
    property var musicAppearance: SettingsService.desktopMusicAppearance
    property bool systemMonitorEnabled: SettingsService.desktopSystemEnabled
    property var systemMonitorDraft: SettingsService.desktopSystemPositions[screen?.name]
    property var systemMonitorAppearance: SettingsService.desktopSystemAppearance
    property bool githubEnabled: SettingsService.desktopGithubEnabled
    property var githubDraft: SettingsService.desktopGithubPositions[screen?.name]
    property var githubAppearance: SettingsService.desktopGithubAppearance
    property bool fetchEnabled: SettingsService.desktopFetchEnabled
    property var fetchDraft: SettingsService.desktopFetchPositions[screen?.name]
    property var fetchAppearance: SettingsService.desktopFetchAppearance
    property bool weatherEnabled: SettingsService.desktopWeatherEnabled
    property var weatherDraft: SettingsService.desktopWeatherPositions[screen?.name]
    property var weatherAppearance: SettingsService.desktopWeatherAppearance
    property bool tasksEnabled: SettingsService.desktopTasksEnabled
    property var tasksDraft: SettingsService.desktopTasksPositions[screen?.name]
    property var tasksAppearance: SettingsService.desktopTasksAppearance
    property bool cavaEnabled: SettingsService.desktopCavaEnabled
    property var cavaAppearance: SettingsService.desktopCavaAppearance
    property Item selected: null
    readonly property bool dragging: clockDrag.pressed || musicDrag.pressed || systemMonitorDrag.pressed || githubDrag.pressed || weatherDrag.pressed || fetchDrag.pressed || tasksDrag.pressed
    readonly property Item current: selected ?? clock

    function setPosition(value) {
        if (selected === music)
            musicDraft = value;
        else if (selected === systemMonitor)
            systemMonitorDraft = value;
        else if (selected === github)
            githubDraft = value;
        else if (selected === fetch)
            fetchDraft = value;
        else if (selected === weather)
            weatherDraft = value;
        else if (selected === tasks)
            tasksDraft = value;
        else if (selected === clock)
            draft = value;
    }

    property bool resizing: false
    property var appearance: SettingsService.desktopClockAppearance

    Binding {
        target: SystemInfoService
        property: "previewClockSeconds"
        value: root.clockEnabled && clock.showSeconds
    }

    function updateAppearance(key, value) {
        const next = Object.assign({}, current.appearance);
        next[key] = value;
        if (selected === music)
            musicAppearance = next;
        else if (selected === systemMonitor)
            systemMonitorAppearance = next;
        else if (selected === github)
            githubAppearance = next;
        else if (selected === fetch)
            fetchAppearance = next;
        else if (selected === weather)
            weatherAppearance = next;
        else if (selected === tasks)
            tasksAppearance = next;
        else if (selected === cava)
            cavaAppearance = next;
        else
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

        const musicPositions = Object.assign({}, SettingsService.desktopMusicPositions);
        if (musicDraft)
            musicPositions[music.output] = musicDraft;
        else
            delete musicPositions[music.output];
        SettingsService.desktopMusicPositions = musicPositions;
        SettingsService.desktopMusicAppearance = musicAppearance;
        SettingsService.desktopMusicEnabled = musicEnabled;

        const systemMonitorPositions = Object.assign({}, SettingsService.desktopSystemPositions);
        if (systemMonitorDraft)
            systemMonitorPositions[systemMonitor.output] = systemMonitorDraft;
        else
            delete systemMonitorPositions[systemMonitor.output];
        SettingsService.desktopSystemPositions = systemMonitorPositions;
        SettingsService.desktopSystemAppearance = systemMonitorAppearance;
        SettingsService.desktopSystemEnabled = systemMonitorEnabled;

        const githubPositions = Object.assign({}, SettingsService.desktopGithubPositions);
        if (githubDraft)
            githubPositions[github.output] = githubDraft;
        else
            delete githubPositions[github.output];
        SettingsService.desktopGithubPositions = githubPositions;
        SettingsService.desktopGithubAppearance = githubAppearance;
        SettingsService.desktopGithubEnabled = githubEnabled;
        const fetchPositions = Object.assign({}, SettingsService.desktopFetchPositions);
        if (fetchDraft)
            fetchPositions[fetch.output] = fetchDraft;
        else
            delete fetchPositions[fetch.output];
        SettingsService.desktopFetchPositions = fetchPositions;
        SettingsService.desktopFetchAppearance = fetchAppearance;
        SettingsService.desktopFetchEnabled = fetchEnabled;
        const weatherPositions = Object.assign({}, SettingsService.desktopWeatherPositions);
        if (weatherDraft)
            weatherPositions[weather.output] = weatherDraft;
        else
            delete weatherPositions[weather.output];
        SettingsService.desktopWeatherPositions = weatherPositions;
        SettingsService.desktopWeatherAppearance = weatherAppearance;
        SettingsService.desktopWeatherEnabled = weatherEnabled;

        const tasksPositions = Object.assign({}, SettingsService.desktopTasksPositions);
        if (tasksDraft)
            tasksPositions[tasks.output] = tasksDraft;
        else
            delete tasksPositions[tasks.output];
        SettingsService.desktopTasksPositions = tasksPositions;
        SettingsService.desktopTasksAppearance = tasksAppearance;
        SettingsService.desktopTasksEnabled = tasksEnabled;

        SettingsService.desktopCavaAppearance = cavaAppearance;
        SettingsService.desktopCavaEnabled = cavaEnabled;
        SettingsService.desktopWidgetsEnabled = picker.widgetsEnabled;
        AppState.editingDesktop = false;
    }

    function moveWidget(x, y, free) {
        const left = current.coordinate(x, current.columns, free);
        const top = current.coordinate(y, current.rows, free);
        setPosition({
            x: (left - current.margin) / Math.max(1, current.travelX),
            y: (top - current.topInset) / Math.max(1, current.travelY),
            size: current.placement.size,
            free: free
        });
    }

    function adjacent(value, stops, direction) {
        const index = stops.indexOf(current.coordinate(value, stops, false));
        return stops[Math.max(0, Math.min(stops.length - 1, index + direction))];
    }

    // Keep the preview below the overlay so the compositor can blur it during edits.
    PanelWindow {
        visible: root.useBlur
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

        Loader {
            anchors.fill: parent
            active: root.useBlur
            visible: root.blurEnabled

            sourceComponent: Rectangle {
                color: Theme.opaqueBg

                WallpaperStill {
                    anchors.fill: parent
                    resolution: wallpaper.resolution
                }
            }
        }
    }

    Item {
        id: canvas
        anchors.fill: parent
        opacity: Math.min(1, root.progress / root.fadeEnd)
        layer.enabled: opacity > 0 && opacity < 1
        focus: true
        enabled: AppState.editingDesktop
        Keys.onPressed: event => canvas.handleKey(event)
        function handleKey(event) {
            if (options.choosingOption)
                return;
            if (event.key === Qt.Key_Escape) {
                AppState.editingDesktop = false;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (!root.clockEnabled && !root.musicEnabled && !root.tasksEnabled && !SettingsService.desktopTasksEnabled && !root.weatherEnabled && !SettingsService.desktopWeatherEnabled && !root.fetchEnabled && !SettingsService.desktopFetchEnabled && !root.githubEnabled && !SettingsService.desktopGithubEnabled && !root.systemMonitorEnabled && !SettingsService.desktopSystemEnabled && !root.cavaEnabled && !SettingsService.desktopClockEnabled && !SettingsService.desktopMusicEnabled && !SettingsService.desktopCavaEnabled)
                    picker.picked("clock");
                else
                    root.save();
            } else if (root.selected && root.selected !== cava && !root.resizing) {
                const free = !!(event.modifiers & Qt.ShiftModifier);
                const dx = Number(event.key === Qt.Key_Right) - Number(event.key === Qt.Key_Left);
                const dy = Number(event.key === Qt.Key_Down) - Number(event.key === Qt.Key_Up);
                if (dx || dy)
                    root.moveWidget(free ? root.current.x + dx : root.adjacent(root.current.x, root.current.columns, dx),
                        free ? root.current.y + dy : root.adjacent(root.current.y, root.current.rows, dy), free);
            }
        }

        // During the fade, each pixel blends directly into the desktop underneath.
        // Once opaque, reveal the matching wallpaper behind the compositor blur.
        Rectangle {
            anchors.fill: parent
            color: Theme.opaqueBg
            opacity: root.blurEnabled ? (1 - root.progress) / (1 - root.fadeEnd) : 1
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

        Canvas {
            anchors.fill: parent
            opacity: root.panelProgress * (root.clockEnabled || root.musicEnabled || root.tasksEnabled || root.weatherEnabled || root.fetchEnabled || root.githubEnabled || root.systemMonitorEnabled || root.cavaEnabled ? 1 : 0.35)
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
            onClicked: root.selected = null
        }

        Rectangle {
            visible: root.dragging
            anchors.centerIn: parent
            width: 1
            height: parent.height
            color: Theme.accent
        }

        Rectangle {
            visible: root.dragging
            anchors.centerIn: parent
            width: parent.width
            height: 1
            color: Theme.accent
        }

        DesktopCava {
            id: cava

            output: root.screen?.name ?? ""
            visible: root.cavaEnabled
            appearance: root.cavaAppearance
            preview: true

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.selected = cava
            }
        }

        DesktopClock {
            id: clock

            output: root.screen?.name ?? ""
            visible: root.clockEnabled
            position: root.draft
            appearance: root.appearance
            border.width: root.selected === clock ? 2 : 0
            border.color: Theme.accent

            WidgetDrag { id: clockDrag; editor: root }
        }

        DesktopMusic {
            id: music

            output: root.screen?.name ?? ""
            visible: root.musicEnabled
            position: root.musicDraft
            appearance: root.musicAppearance
            border.width: root.selected === music ? 2 : 0
            border.color: Theme.accent

            WidgetDrag { id: musicDrag; editor: root }
        }

        DesktopSystem {
            id: systemMonitor

            output: root.screen?.name ?? ""
            visible: root.systemMonitorEnabled
            position: root.systemMonitorDraft
            appearance: root.systemMonitorAppearance
            border.width: root.selected === systemMonitor ? 2 : 0
            border.color: Theme.accent

            WidgetDrag { id: systemMonitorDrag; editor: root }
        }

        DesktopGithub {
            id: github

            output: root.screen?.name ?? ""
            visible: root.githubEnabled
            position: root.githubDraft
            appearance: root.githubAppearance
            border.width: root.selected === github ? 2 : 0
            border.color: Theme.accent

            WidgetDrag { id: githubDrag; editor: root }
        }

        DesktopFetch {
            id: fetch

            output: root.screen?.name ?? ""
            visible: root.fetchEnabled
            position: root.fetchDraft
            appearance: root.fetchAppearance
            border.width: root.selected === fetch ? 2 : 0
            border.color: Theme.accent

            WidgetDrag { id: fetchDrag; editor: root }
        }

        DesktopWeather {
            id: weather

            output: root.screen?.name ?? ""
            visible: root.weatherEnabled
            position: root.weatherDraft
            appearance: root.weatherAppearance
            border.width: root.selected === weather ? 2 : 0
            border.color: Theme.accent

            WidgetDrag { id: weatherDrag; editor: root }
        }

        DesktopTasks {
            id: tasks
            preview: true

            output: root.screen?.name ?? ""
            visible: root.tasksEnabled
            position: root.tasksDraft
            appearance: root.tasksAppearance
            border.width: root.selected === tasks ? 2 : 0
            border.color: Theme.accent

            WidgetDrag { id: tasksDrag; editor: root }
        }

        Repeater {
            model: root.selected === cava ? 0 : 4

            MouseArea {
                id: handle

                required property int index
                readonly property bool horizontal: index < 2
                readonly property bool leading: index % 2 === 0
                property point start
                property rect frame
                visible: root.selected !== null && !root.dragging
                width: Constants.size2Xl
                height: width
                x: root.current.x + root.current.width * (horizontal ? (leading ? 0 : 1) : 0.5) - width / 2
                y: root.current.y + root.current.height * (horizontal ? 0.5 : (leading ? 0 : 1)) - height / 2
                cursorShape: horizontal ? Qt.SizeHorCursor : Qt.SizeVerCursor
                hoverEnabled: true
                preventStealing: true

                onPressed: mouse => {
                    start = mapToItem(canvas, mouse.x, mouse.y);
                    frame = Qt.rect(root.current.x, root.current.y, root.current.width, root.current.height);
                    root.resizing = true;
                }
                onReleased: root.resizing = false
                onCanceled: root.resizing = false
                onPositionChanged: mouse => {
                    if (!pressed)
                        return;
                    const point = mapToItem(canvas, mouse.x, mouse.y);
                    const widget = root.current;
                    const w = frame.width;
                    const h = frame.height;
                    const length = horizontal ? w : h;
                    const origin = horizontal ? frame.x : frame.y;
                    const delta = horizontal ? point.x - start.x : point.y - start.y;
                    const inset = horizontal ? widget.margin : widget.topInset;
                    const span = horizontal ? widget.availableWidth : widget.availableHeight;
                    const anchor = leading ? origin + length : origin;
                    let edge = (leading ? origin : origin + length) + delta;
                    // Snap only the dragged edge to the same dots used for movement.
                    if (!(mouse.modifiers & Qt.ShiftModifier))
                        edge = widget.coordinate(edge, widget.gridStops(inset, span, widget.margin), false);

                    const factor = (leading ? anchor - edge : edge - anchor) / length;
                    const limit = (leading ? anchor - inset : inset + span - anchor) / length;
                    const crossLimit = horizontal ? widget.availableHeight / h : widget.availableWidth / w;
                    const minFactor = widget === tasks ? 180 / w : Math.min(1, Math.max(Constants.size5Xl / w, Constants.size3Xl / h));
                    const ratio = Math.min(limit, crossLimit, Math.max(minFactor, factor));
                    const size = { width: Math.round(w * ratio), height: Math.round(h * ratio) };
                    // Keep the opposite edge fixed and center the other axis within the desktop.
                    const left = horizontal ? (leading ? anchor - size.width : anchor)
                        : Math.max(widget.margin, Math.min(widget.margin + widget.availableWidth - size.width, Math.round(frame.x + (w - size.width) / 2)));
                    const top = !horizontal ? (leading ? anchor - size.height : anchor)
                        : Math.max(widget.topInset, Math.min(widget.topInset + widget.availableHeight - size.height, Math.round(frame.y + (h - size.height) / 2)));
                    // Normalize against the new travel, before the frame bindings update.
                    root.setPosition({
                        x: (left - root.current.margin) / Math.max(1, root.current.availableWidth - size.width),
                        y: (top - root.current.topInset) / Math.max(1, root.current.availableHeight - size.height),
                        size: size,
                        free: true
                    });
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

            entries: [
                { key: "clock", label: "Clock", icon: "clock", active: root.clockEnabled },
                { key: "music", label: "Music", icon: "music", active: root.musicEnabled },
                { key: "systemMonitor", label: "System Monitor", icon: "cpu", active: root.systemMonitorEnabled },
                { key: "github", label: "GitHub Contributions", icon: "github", active: root.githubEnabled },
                { key: "fetch", label: "Profile", icon: "profile", active: root.fetchEnabled },
                { key: "weather", label: "Weather", icon: "cloud", active: root.weatherEnabled },
                { key: "tasks", label: "Tasks", icon: "clipboard", active: root.tasksEnabled },
                { key: "cava", label: "CAVA", icon: "volume", active: root.cavaEnabled }
            ]
            visible: !root.selected
            opacity: root.panelProgress
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Constants.size2Xl - (1 - root.panelProgress) * Constants.sizeLg
            onPicked: key => {
                if (key === "clock") {
                    root.clockEnabled = true;
                    root.selected = clock;
                } else if (key === "music") {
                    root.musicEnabled = true;
                    root.selected = music;
                } else if (key === "systemMonitor") {
                    root.systemMonitorEnabled = true;
                    root.selected = systemMonitor;
                } else if (key === "github") {
                    root.githubEnabled = true;
                    root.selected = github;
                } else if (key === "fetch") {
                    root.fetchEnabled = true;
                    root.selected = fetch;
                } else if (key === "weather") {
                    root.weatherEnabled = true;
                    root.selected = weather;
                } else if (key === "tasks") {
                    root.tasksEnabled = true;
                    root.selected = tasks;
                } else if (key === "cava") {
                    root.cavaEnabled = true;
                    root.selected = cava;
                }
                canvas.forceActiveFocus();
            }
            onRemoved: key => {
                if (key === "clock")
                    root.clockEnabled = false;
                else if (key === "music")
                    root.musicEnabled = false;
                else if (key === "systemMonitor")
                    root.systemMonitorEnabled = false;
                else if (key === "github")
                    root.githubEnabled = false;
                else if (key === "fetch")
                    root.fetchEnabled = false;
                else if (key === "weather")
                    root.weatherEnabled = false;
                else if (key === "tasks")
                    root.tasksEnabled = false;
                else if (key === "cava")
                    root.cavaEnabled = false;
            }
            onCanceled: AppState.editingDesktop = false
            onAccepted: root.save()
        }

        Component {
            id: clockControls

            ClockAppearancePanel {
                targetClock: clock
                onEdited: (key, value) => root.updateAppearance(key, value)
                onLayoutPicked: settings => {
                    root.appearance = Object.assign({}, root.appearance, settings);
                    canvas.forceActiveFocus();
                }
            }
        }

        Component {
            id: musicControls

            MusicAppearancePanel {
                targetMusic: music
                onEdited: (key, value) => root.updateAppearance(key, value)
                onLayoutPicked: compact => {
                    if (music.compact !== compact) {
                        root.updateAppearance("compact", compact);
                        root.musicDraft = Object.assign({}, root.musicDraft, { size: undefined });
                    }
                    canvas.forceActiveFocus();
                }
            }
        }

        Component {
            id: systemControls

            SystemAppearancePanel {
                targetSystem: systemMonitor
                onEdited: (key, value) => root.updateAppearance(key, value)
            }
        }

        Component {
            id: tasksControls

            ThemedSegmented {
                Layout.alignment: Qt.AlignHCenter
                model: [
                    { label: "Small", value: Constants.sizeSm },
                    { label: "Medium", value: Constants.sizeMd },
                    { label: "Large", value: Constants.sizeLg }
                ]
                currentValue: tasks.textSize
                onActivated: value => root.updateAppearance("textSize", value)
            }
        }

        Component {
            id: weatherControls

            ThemedSegmented {
                Layout.alignment: Qt.AlignHCenter
                model: [
                    { label: "Minimal", value: "Minimal" },
                    { label: "Classic", value: "Classic" },
                    { label: "Detailed", value: "Detailed" }
                ]
                currentValue: weather.style
                onActivated: value => root.updateAppearance("style", value)
            }
        }

        Component {
            id: fetchControls

            ColumnLayout {
                spacing: Constants.sizeSm

                RowLayout {
                    spacing: Constants.sizeXs

                    Repeater {
                        model: ["Minimal", "Classic", "Detailed"]

                        WidgetPreviewCard {
                            id: preview

                            required property string modelData

                            text: modelData
                            selected: fetch.style === modelData
                            onClicked: root.updateAppearance("style", modelData)

                            contentItem: Item {
                                FetchContent {
                                    anchors.centerIn: parent
                                    style: preview.modelData
                                    widget: fetch
                                    preview: true
                                    scale: Math.min(parent.width / width, parent.height / height)
                                }
                            }
                        }
                    }
                }

                GridLayout {
                    columns: 2
                    uniformCellWidths: true
                    columnSpacing: Constants.sizeLg
                    rowSpacing: Constants.sizeXs

                    Repeater {
                        model: [
                            { label: "Avatar", key: "showAvatar" },
                            { label: "Banner", key: "banner" },
                            { label: "Username", key: "showName" },
                            { label: "Color palette", key: "showPalette" }
                        ]

                        Settings.SettingToggle {
                            id: option
                            required property var modelData

                            label: modelData.label
                            onToggled: checked => {
                                if (modelData.key === "banner")
                                    root.updateAppearance(fetch.style, Object.assign({}, fetch.appearance[fetch.style], { banner: checked }));
                                else
                                    root.updateAppearance(modelData.key, checked);
                            }

                            Binding {
                                target: option
                                property: "checked"
                                value: option.modelData.key === "banner" ? fetch.bannerFor(fetch.style) : fetch[option.modelData.key]
                            }
                        }
                    }
                }
            }
        }

        Component {
            id: githubControls

            ColumnLayout {
                spacing: Constants.sizeSm

                RowLayout {
                    spacing: Constants.sizeXs

                    Repeater {
                        model: ["Minimal", "Classic", "Detailed"]

                        WidgetPreviewCard {
                            id: preview

                            required property string modelData

                            text: modelData
                            selected: github.style === modelData
                            onClicked: root.updateAppearance("style", modelData)

                            contentItem: Item {
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 3

                                    Rectangle {
                                        visible: preview.modelData === "Detailed"
                                        width: 30
                                        height: 3
                                        radius: 1
                                        color: Theme.fg
                                    }

                                    Grid {
                                        columns: 10
                                        spacing: 1

                                        Repeater {
                                            model: 40

                                            Rectangle {
                                                required property int index
                                                width: 4
                                                height: 4
                                                radius: 1
                                                color: index % 3 ? Theme.bgSelected : Theme.accent
                                            }
                                        }
                                    }

                                    Rectangle {
                                        visible: preview.modelData !== "Minimal"
                                        anchors.right: parent.right
                                        width: 18
                                        height: 3
                                        radius: 1
                                        color: Theme.accent
                                    }
                                }
                            }
                        }
                    }
                }

                ThemedSegmented {
                    Layout.alignment: Qt.AlignHCenter
                    model: [
                        { label: "13 weeks", value: 13 },
                        { label: "26 weeks", value: 26 },
                        { label: "Full year", value: 0 }
                    ]
                    currentValue: github.weeks
                    onActivated: value => {
                        if (github.weeks === value)
                            return;
                        root.updateAppearance("weeks", value);
                        root.githubDraft = Object.assign({}, root.githubDraft, { size: undefined });
                    }
                }
            }
        }

        Component {
            id: cavaControls

            CavaAppearancePanel {
                targetCava: cava
                onEdited: (key, value) => root.updateAppearance(key, value)
            }
        }

    }

    // The grid and widgets must be behind this surface for the compositor to blur them.
    PanelWindow {
        id: optionsWindow

        screen: root.screen
        // Mapping a window with exclusive focus mid-press can cancel the canvas grab.
        property bool panelOpen: false
        function syncPanel() {
            if (!root.dragging && !root.resizing)
                panelOpen = root.selected !== null;
        }
        Connections {
            target: root
            function onSelectedChanged() { Qt.callLater(optionsWindow.syncPanel); }
            function onDraggingChanged() { Qt.callLater(optionsWindow.syncPanel); }
        }
        visible: root.visible && panelOpen
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell"
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: AppState.editingDesktop ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: Qt.alpha(Theme.bg, 0)
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        mask: Region {
            x: Math.round(options.x + (options.width - width) / 2)
            y: Math.round(options.y + (options.height - height) / 2)
            width: options.visible ? Math.round(options.width * options.scale) : 0
            height: options.visible ? Math.round(options.height * options.scale) : 0
            radius: Math.round(options.radius * options.scale)
        }
        BackgroundEffect.blurRegion: root.blurEnabled && options.color.a > 0 ? optionsWindow.mask : null

        WidgetAppearancePanel {
            id: options

            title: root.selected === cava ? "CAVA" : root.selected === tasks ? "Tasks" : root.selected === weather ? "Weather" : root.selected === fetch ? "Profile" : root.selected === github ? "GitHub Contributions" : root.selected === systemMonitor ? "System Monitor" : root.selected === music ? "Music" : "Clock"
            targetWidget: root.selected === cava ? null : root.selected === tasks ? tasks : root.selected === weather ? weather : root.selected === fetch ? fetch : root.selected === github ? github : root.selected === systemMonitor ? systemMonitor : root.selected === music ? music : clock
            controls: root.selected === cava ? cavaControls : root.selected === tasks ? tasksControls : root.selected === weather ? weatherControls : root.selected === fetch ? fetchControls : root.selected === github ? githubControls : root.selected === systemMonitor ? systemControls : root.selected === music ? musicControls : clockControls
            visible: !root.dragging && !root.resizing
            focus: true
            Keys.onPressed: event => canvas.handleKey(event)
            opacity: root.panelProgress
            readonly property bool onRight: root.current.x + root.current.width / 2 < canvas.width / 2
            readonly property real slide: (1 - root.panelProgress) * Constants.sizeLg
            scale: Math.min(1, (canvas.height - 2 * Constants.sizeLg) / height, (canvas.width - 2 * Constants.sizeLg) / width)
            transformOrigin: Item.Center
            readonly property real inset: Constants.sizeLg - width * (1 - scale) / 2
            x: onRight ? canvas.width - width - inset + slide : inset - slide
            y: Math.round((canvas.height - height) / 2)
            onEdited: (key, value) => root.updateAppearance(key, value)
            onBrowseWidgets: {
                canvas.forceActiveFocus();
                root.selected = null;
            }
            onRemoveWidget: {
                picker.removed(root.selected === cava ? "cava" : root.selected === tasks ? "tasks" : root.selected === weather ? "weather" : root.selected === fetch ? "fetch" : root.selected === github ? "github" : root.selected === systemMonitor ? "systemMonitor" : root.selected === music ? "music" : "clock");
                canvas.forceActiveFocus();
                root.selected = null;
            }
            onResetRequested: {
                canvas.forceActiveFocus();
                root.setPosition(null);
                if (root.selected === music)
                    root.musicAppearance = {};
                else if (root.selected === systemMonitor)
                    root.systemMonitorAppearance = {};
                else if (root.selected === github)
                    root.githubAppearance = {};
                else if (root.selected === fetch)
                    root.fetchAppearance = { style: "Detailed" };
                else if (root.selected === weather)
                    root.weatherAppearance = { style: "Detailed" };
                else if (root.selected === tasks)
                    root.tasksAppearance = {};
                else if (root.selected === cava)
                    root.cavaAppearance = {};
                else
                    root.appearance = { radius: 32 };
            }
            onCanceled: AppState.editingDesktop = false
            onAccepted: root.save()
        }
    }
}
