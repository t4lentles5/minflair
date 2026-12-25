import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.WallpaperSelector.Components

Item {
    id: root

    property var widget: null
    property string searchText: ""
    property alias initialFocusItem: searchField
    readonly property int visibleCards: 5
    readonly property int cardItemWidth: 210
    readonly property int cardItemHeight: 136
    readonly property int searchBarHeight: 38
    readonly property int layoutSpacing: Constants.sizeLg
    readonly property int infoHeight: 20
    // Reserve the same extra width for the selection wherever it appears.
    readonly property int previewWidth: 188
    readonly property real selectedWidth: implicitWidth - (visibleCards - 1) * (previewWidth + layoutSpacing)
    property bool positioning: false
    // Interpolate one index so scrolling and card geometry stay in sync.
    property real visualIndex: 0
    property int repeatDirection: 0

    onActiveFocusChanged: {
        if (!activeFocus)
            repeatDirection = 0;
    }
    onVisibleChanged: {
        if (!visible)
            repeatDirection = 0;
    }
    readonly property string previewSource: wallView.currentItem?.rawPath ?? ""

    ListModel { id: swatches }

    function updateSwatches(variants) {
        // Keep existing delegates alive so shared positions animate between palettes.
        const accents = variants.map(variant => variant.accent).filter(Boolean);
        for (let i = 0; i < accents.length; ++i) {
            if (i < swatches.count)
                swatches.setProperty(i, "accent", accents[i]);
            else
                swatches.append({accent: accents[i]});
        }
        if (swatches.count > accents.length)
            swatches.remove(accents.length, swatches.count - accents.length);
    }

    onPreviewSourceChanged: {
        paletteDelay.stop();
        if (previewSource)
            paletteDelay.restart();
    }

    function requestPreview() {
        if (!previewSource || previewWorker.running)
            return;

        previewWorker.sourcePath = previewSource;
        previewWorker.command = ["python3", Quickshell.shellDir + "/Scripts/theme/generate_theme.py", "--preview", previewSource];
        previewWorker.running = true;
    }

    Timer {
        id: paletteDelay

        interval: Constants.animUltraFast
        onTriggered: root.requestPreview()
    }

    Process {
        id: previewWorker

        property string sourcePath: ""

        stdout: StdioCollector { id: previewOutput }
        onExited: exitCode => {
            // While extracting, skip intermediate selections and only process the latest.
            if (sourcePath !== root.previewSource) {
                if (!paletteDelay.running)
                    Qt.callLater(root.requestPreview);
                return;
            }

            let variants = [];
            if (exitCode === 0) {
                try {
                    variants = JSON.parse(previewOutput.text);
                } catch (error) {
                    console.warn("Invalid wallpaper preview:", error);
                }
            }
            root.updateSwatches(variants);
        }
    }

    readonly property int middleSlot: Math.floor(visibleCards / 2)

    function firstSlot(selected) {
        return Math.max(0, Math.min(selected - middleSlot, filteredModel.count - visibleCards));
    }

    function cardOffset(index) {
        const slot = index - (wallView.contentX - wallView.originX) / cardItemWidth;
        const extra = selectedWidth - previewWidth;
        const shift = extra * Math.max(0, Math.min(1, (index - visualIndex + 1) / 2));
        return slot * (previewWidth + layoutSpacing - cardItemWidth) + (previewWidth - cardItemWidth) / 2 + shift;
    }

    // Only user navigation applies a wallpaper. Opening the selector and
    // rebuilding its model also change currentIndex, but must not apply it.
    function applyHighlight() {
        highlightDelay.stop();
        if (positioning || wallView.currentIndex < 0)
            return;

        const path = filteredModel.get(wallView.currentIndex)?.rawPath;
        if (path && path !== WallpaperManager.displayPath)
            WallpaperManager.requestWallpaper(path);
    }

    Timer {
        id: highlightDelay

        interval: Constants.animFast
        onTriggered: root.applyHighlight()
    }

    function selectIndex(idx, direction = 0) {
        repeatDirection = direction;
        if (filteredModel.count === 0)
            return ;

        let newIdx = Math.max(0, Math.min(idx, filteredModel.count - 1));
        if (newIdx === wallView.currentIndex && !wallView.moving)
            return;

        wallView.cancelFlick();
        wallView.currentIndex = newIdx;
        wallView.positionSelection();
        if (direction)
            highlightDelay.restart();
        else
            applyHighlight();
    }

    function releaseKey(event) {
        if (event.isAutoRepeat)
            return;

        if ((event.key === Qt.Key_Right && repeatDirection === 1) || (event.key === Qt.Key_Left && repeatDirection === -1)) {
            repeatDirection = 0;
            if (highlightDelay.running)
                applyHighlight();
        }
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Right || event.key === Qt.Key_Left) {
            const direction = event.key === Qt.Key_Right ? 1 : -1;
            // The first repeat starts continuous motion. Further repeats must not restart easing.
            const continuous = event.isAutoRepeat && Constants.animUltraFast > 0;
            if (!continuous || repeatDirection !== direction)
                root.selectIndex(wallView.currentIndex + direction, continuous ? direction : 0);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_PageDown) {
            root.selectIndex(wallView.currentIndex + root.visibleCards);
            event.accepted = true;
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_PageUp) {
            root.selectIndex(wallView.currentIndex - root.visibleCards);
            event.accepted = true;
        } else if (event.key === Qt.Key_Home) {
            root.selectIndex(0);
            event.accepted = true;
        } else if (event.key === Qt.Key_End) {
            root.selectIndex(filteredModel.count - 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            let idx = wallView.currentIndex >= 0 ? wallView.currentIndex : 0;
            if (filteredModel.count > idx) {
                let wall = filteredModel.get(idx);
                setWallpaper(wall.rawPath);
                event.accepted = true;
            }
        } else if (event.key === Qt.Key_Escape) {
            if (highlightDelay.running)
                applyHighlight();
            if (root.widget && root.widget.close !== undefined)
                root.widget.close();
            else if (root.widget && root.widget.isOpen !== undefined)
                root.widget.isOpen = false;
            else
                AppState.activeWidget = "";
            event.accepted = true;
        }
    }

    function filterWallpapers(query) {
        highlightDelay.stop();
        root.repeatDirection = 0;
        root.positioning = true;
        slide.stop();
        wallView.cancelFlick();
        filteredModel.clear();
        query = query.toLowerCase();
        for (let i = 0; i < wallModel.count; i++) {
            let wall = wallModel.get(i);
            if (wall.name.toLowerCase().includes(query))
                filteredModel.append(wall);

        }
        let selected = filteredModel.count ? 0 : -1;
        for (let j = 0; j < filteredModel.count; j++) {
            if (filteredModel.get(j).rawPath === WallpaperManager.displayPath) {
                selected = j;
                break;
            }
        }
        wallView.currentIndex = selected;
        wallView.forceLayout();
        wallView.positionSelection();
        root.positioning = false;
    }

    function setWallpaper(targetPath) {
        if (!targetPath)
            return ;

        highlightDelay.stop();
        if (targetPath !== WallpaperManager.displayPath)
            WallpaperManager.requestWallpaper(targetPath);
        if (root.widget && root.widget.close !== undefined)
            root.widget.close();
        else if (root.widget && root.widget.isOpen !== undefined)
            root.widget.isOpen = false;
        else
            AppState.activeWidget = "";
    }

    function resetWallpaperSelector() {
        highlightDelay.stop();
        searchField.text = "";
        if (wallModel.count > 0)
            filterWallpapers("");

        loadWallpapersProc.lines = [];
        loadWallpapersProc.running = true;
        searchField.forceActiveFocus();
    }

    onVisualIndexChanged: {
        if (!wallView.moving)
            wallView.contentX = wallView.originX + firstSlot(visualIndex) * cardItemWidth;

    }
    implicitWidth: visibleCards * cardItemWidth
    implicitHeight: searchBarHeight + 2 * layoutSpacing + cardItemHeight + infoHeight
    width: implicitWidth
    height: implicitHeight
    focus: true
    Keys.priority: Keys.BeforeItem
    Keys.onReleased: event => root.releaseKey(event)
    Keys.onPressed: (event) => {
        return root.handleKey(event);
    }
    Component.onCompleted: {
        resetWallpaperSelector();
    }

    ListModel {
        id: wallModel
    }

    ListModel {
        id: filteredModel
    }

    Process {
        id: loadWallpapersProc

        property var lines: []

        command: ["bash", "-c", "find ~/Pictures/Wallpapers -maxdepth 2 -type f 2>/dev/null | grep -iE '\\.(jpg|jpeg|png|webp|gif|mp4|webm)$'"]
        onExited: function(exitCode) {
            let sortedLines = lines.sort(function(a, b) {
                return a.name.localeCompare(b.name);
            });
            let changed = (sortedLines.length !== wallModel.count);
            if (!changed) {
                for (let k = 0; k < sortedLines.length; k++) {
                    if (sortedLines[k].rawPath !== wallModel.get(k).rawPath) {
                        changed = true;
                        break;
                    }
                }
            }
            if (changed || wallModel.count === 0) {
                wallModel.clear();
                for (let i = 0; i < sortedLines.length; i++) {
                    wallModel.append(sortedLines[i]);
                }
                filterWallpapers(searchField.text);
            }
            lines = [];
        }

        stdout: SplitParser {
            onRead: function(data) {
                let linesArr = data.split('\n');
                for (let i = 0; i < linesArr.length; i++) {
                    let rawPath = linesArr[i].trim();
                    if (rawPath !== "") {
                        let parts = rawPath.split('/');
                        let fileName = parts[parts.length - 1];
                        loadWallpapersProc.lines.push({
                            "rawPath": rawPath,
                            "name": fileName
                        });
                    }
                }
            }
        }

    }

    ColumnLayout {
        anchors.fill: parent
        spacing: root.layoutSpacing

        Item {
            id: topContainer

            Layout.fillWidth: true
            Layout.preferredHeight: SettingsService.usesBottomDrawer ? root.infoHeight : root.searchBarHeight
        }

        Item {
            id: wallContainer

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: root.cardItemHeight
            clip: true

            GhostEmptyState {
                anchors.centerIn: parent
                width: parent.width
                visible: filteredModel.count === 0 && !loadWallpapersProc.running
                icon: wallModel.count ? "search" : "picture"
                text: wallModel.count ? "No matching wallpapers" : "No wallpapers found"
                description: wallModel.count ? "Try another filename or clear the search." : "Add images or videos to ~/Pictures/Wallpapers."
                isAnimating: visible
            }

            ListView {
                id: wallView

                property real dragStart: 0
                property real dragSelection: 0

                function positionSelection() {
                    slide.stop();
                    if (currentIndex < 0)
                        return ;

                    if (root.positioning || !Constants.durationFactor || root.visualIndex === currentIndex) {
                        root.visualIndex = currentIndex;
                        contentX = originX + root.firstSlot(currentIndex) * root.cardItemWidth;
                        return ;
                    }
                    const distance = Math.abs(currentIndex - root.visualIndex);
                    slide.duration = root.repeatDirection ? Math.max(1, Math.round(distance * Constants.animUltraFast)) : Constants.animNormal;
                    slide.easing.type = root.repeatDirection ? Easing.Linear : Easing.InOutSine;
                    slide.to = currentIndex;
                    slide.start();
                }

                anchors.fill: parent
                orientation: ListView.Horizontal
                model: filteredModel
                highlightFollowsCurrentItem: false
                onMovementStarted: {
                    root.repeatDirection = 0;
                    slide.stop();
                    dragStart = (contentX - originX) / root.cardItemWidth;
                    dragSelection = root.visualIndex;
                }
                onContentXChanged: {
                    if (!moving || root.positioning || count <= root.visibleCards)
                        return ;

                    const first = (contentX - originX) / root.cardItemWidth;
                    const last = count - root.visibleCards;
                    const start = Math.max(0, 1 - Math.abs(first - dragStart));
                    const left = Math.max(0, 1 - first);
                    const right = Math.max(0, 1 - (last - first));
                    const centered = first + root.middleSlot;
                    const target = centered + (right - left) * root.middleSlot;
                    const initial = dragSelection + first - dragStart;
                    root.visualIndex = target + (initial - target) * start;
                }
                snapMode: ListView.SnapToItem
                onMovementEnded: {
                    if (root.positioning || count <= root.visibleCards)
                        return ;

                    const first = Math.round((contentX - originX) / root.cardItemWidth);
                    const last = count - root.visibleCards;
                    currentIndex = first <= 0 ? 0 : (first >= last ? count - 1 : first + root.middleSlot);
                    positionSelection();
                    root.applyHighlight();
                }
                cacheBuffer: root.cardItemWidth * 2
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.HorizontalFlick
                visible: filteredModel.count > 0

                NumberAnimation {
                    id: slide

                    target: root
                    property: "visualIndex"
                    onFinished: {
                        const direction = root.repeatDirection;
                        if (direction && Constants.animUltraFast > 0)
                            root.selectIndex(wallView.currentIndex + direction, direction);
                    }
                }

                HoverHandler {
                    // Track the pointer in the fixed viewport. Moving cards under
                    // a stationary pointer must not override keyboard navigation.
                    property point lastPosition: Qt.point(-1, -1)

                    onHoveredChanged: {
                        if (!hovered)
                            lastPosition = Qt.point(-1, -1);
                    }
                    onPointChanged: {
                        const pos = point.scenePosition;
                        const moved = lastPosition.x >= 0 && (lastPosition.x !== pos.x || lastPosition.y !== pos.y);
                        lastPosition = pos;
                        if (!moved || point.pressedButtons || wallView.moving || root.positioning)
                            return;

                        const local = wallView.contentItem.mapFromItem(null, pos.x, pos.y);
                        const card = wallView.contentItem.childAt(local.x, local.y);
                        if (card && card.selectorRoot === root && card.index !== wallView.currentIndex)
                            root.selectIndex(card.index);
                    }
                }

                WheelHandler {
                    property real remainder: 0

                    orientation: Qt.Vertical
                    onWheel: (event) => {
                        remainder += event.angleDelta.y;
                        const steps = Math.trunc(remainder / 120);
                        if (steps) {
                            remainder -= steps * 120;
                            root.selectIndex(wallView.currentIndex - steps);
                        }
                    }
                }

                delegate: WallpaperCardDelegate {
                    selectorRoot: root
                }

            }

        }

        Item {
            id: bottomContainer

            Layout.fillWidth: true
            Layout.preferredHeight: SettingsService.usesBottomDrawer ? root.searchBarHeight : root.infoHeight
        }

    }

    RowLayout {
        parent: SettingsService.usesBottomDrawer ? topContainer : bottomContainer
        anchors.fill: parent
        visible: wallView.currentIndex >= 0 && filteredModel.count > 0

        spacing: Constants.sizeXs

        ThemedText {
            Layout.minimumWidth: 0
            text: (wallView.currentItem?.name ?? "").replace(/\.[^.]+$/, "")
            customSize: Constants.sizeSm
            color: Theme.fg
            elide: Text.ElideRight
        }

        ListView {
            orientation: ListView.Horizontal
            interactive: false
            spacing: Constants.size2Xs
            implicitHeight: Constants.sizeSm
            implicitWidth: count * Constants.sizeSm + Math.max(0, count - 1) * spacing
            model: swatches

            add: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Constants.animFast }
            }
            remove: Transition {
                NumberAnimation { property: "opacity"; to: 0; duration: Constants.animFast }
            }

            delegate: Rectangle {
                required property string accent

                width: Constants.sizeSm
                height: width
                radius: width / 2
                color: accent
                border.width: Constants.hairline
                border.color: Theme.border

                Behavior on color {
                    enabled: root.visible && Constants.durationFactor > 0
                    ColorAnimation {
                        duration: Constants.animSlow
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        ThemedText {
            text: (wallView.currentIndex + 1) + " / " + filteredModel.count
            customSize: Constants.captionSize
            color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
        }

    }

    ThemedSearchBar {
        id: searchField

        parent: SettingsService.usesBottomDrawer ? bottomContainer : topContainer
        anchors.fill: parent
        preferredHeight: root.searchBarHeight
        placeholderText: "Search wallpapers..."
        customSize: Constants.sizeMd
        onSearchRequested: (text) => {
            root.filterWallpapers(text);
            if (text && filteredModel.count)
                highlightDelay.restart();
        }
        textField.Keys.onReleased: event => root.releaseKey(event)
        textField.Keys.onPressed: (event) => {
            return root.handleKey(event);
        }
    }

}
