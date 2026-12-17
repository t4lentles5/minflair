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

    function selectIndex(idx) {
        if (filteredModel.count === 0)
            return ;

        let newIdx = Math.max(0, Math.min(idx, filteredModel.count - 1));
        wallView.cancelFlick();
        wallView.currentIndex = newIdx;
        wallView.positionSelection();
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Right) {
            root.selectIndex(wallView.currentIndex + 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Left) {
            root.selectIndex(wallView.currentIndex - 1);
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
            if (filteredModel.get(j).name === WallpaperManager.currentWallpaper) {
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

        let parts = targetPath.split('/');
        let wallName = parts[parts.length - 1];
        WallpaperManager.applyWallpaperWithSync(wallName, targetPath);
        if (root.widget && root.widget.close !== undefined)
            root.widget.close();
        else if (root.widget && root.widget.isOpen !== undefined)
            root.widget.isOpen = false;
        else
            AppState.activeWidget = "";
    }

    function resetWallpaperSelector() {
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

        command: ["bash", "-c", "find ~/Pictures/Wallpapers -maxdepth 2 -type f 2>/dev/null | grep -iE '\\.(jpg|jpeg|png|webp|gif)$'"]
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
                            "filePath": "file://" + rawPath,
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
            Layout.preferredHeight: SettingsService.barConvexMode ? root.infoHeight : root.searchBarHeight
        }

        Item {
            id: wallContainer

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: root.cardItemHeight
            clip: true

            GhostEmptyState {
                anchors.centerIn: parent
                visible: filteredModel.count === 0 && !loadWallpapersProc.running
                text: searchField.text === "" ? "No wallpapers in ~/Pictures/Wallpapers" : "No wallpapers found"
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
                    slide.to = currentIndex;
                    slide.start();
                }

                anchors.fill: parent
                orientation: ListView.Horizontal
                model: filteredModel
                highlightFollowsCurrentItem: false
                onMovementStarted: {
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
                }
                cacheBuffer: root.cardItemWidth * 2
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.HorizontalFlick
                visible: filteredModel.count > 0

                NumberAnimation {
                    id: slide

                    target: root
                    property: "visualIndex"
                    duration: Math.round(180 * Constants.durationFactor)
                    easing.type: Easing.OutCubic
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
            Layout.preferredHeight: SettingsService.barConvexMode ? root.searchBarHeight : root.infoHeight
        }

    }

    RowLayout {
        parent: SettingsService.barConvexMode ? topContainer : bottomContainer
        anchors.fill: parent
        visible: wallView.currentIndex >= 0 && filteredModel.count > 0

        ThemedText {
            Layout.fillWidth: true
            text: wallView.currentItem ? wallView.currentItem.name : ""
            customSize: Constants.sizeSm
            color: Theme.fg
            elide: Text.ElideRight
        }

        ThemedText {
            text: (wallView.currentIndex + 1) + "/" + filteredModel.count
            customSize: Constants.sizeSm
            color: Theme.fg
        }

    }

    ThemedSearchBar {
        id: searchField

        parent: SettingsService.barConvexMode ? bottomContainer : topContainer
        anchors.fill: parent
        preferredHeight: root.searchBarHeight
        placeholderText: "Search wallpapers..."
        customSize: Constants.sizeMd
        onSearchRequested: (text) => {
            return root.filterWallpapers(text);
        }
        textField.Keys.onPressed: (event) => {
            return root.handleKey(event);
        }
    }

}
