import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Clipboard.Components

Item {
    id: root

    property var widget: null
    property string searchText: ""
    property alias initialFocusItem: searchField
    property int maxVisibleItems: 7
    readonly property bool isSearching: searchField.text.trim() !== ""
    readonly property int currentItemCount: ClipboardService.filteredModel ? ClipboardService.filteredModel.count : 0
    readonly property int targetVisibleItems: {
        if (!isSearching)
            return maxVisibleItems;

        if (currentItemCount === 0)
            return maxVisibleItems;

        return Math.min(currentItemCount, maxVisibleItems);
    }
    property int visibleItems: targetVisibleItems
    property int preferredContentWidth: 640
    readonly property int searchBarHeight: Constants.size4Xl
    readonly property int itemHeight: 44
    readonly property int selectedItemHeight: 44
    readonly property int imageItemHeight: 56
    readonly property int selectedImageItemHeight: 56
    readonly property int listSpacing: Constants.sizeXs
    readonly property int layoutSpacing: Constants.sizeSm
    readonly property int visibleListHeight: {
        if (!currentItemCount)
            return emptyState.implicitHeight + Constants.sizeLg * 2;

        let totalHeight = 0;
        let count = Math.min(targetVisibleItems, currentItemCount);
        for (let i = 0; i < count; i++) {
            let item = ClipboardService.filteredModel.get(i);
            let selected = i === clipboardView.currentIndex;
            totalHeight += item.isImage ? (selected ? selectedImageItemHeight : imageItemHeight) : (selected ? selectedItemHeight : itemHeight);
        }
        return totalHeight + Math.max(0, count - 1) * listSpacing;
    }
    property bool isClearingAll: false
    property string previewImageId: ""

    function closeWidget() {
        if (root.widget && typeof root.widget.close === "function")
            root.widget.close();
        else if (root.widget && root.widget.isOpen !== undefined)
            root.widget.isOpen = false;
        else
            AppState.activeWidget = "";
    }

    function startClearAllAnimation() {
        if (isClearingAll || ClipboardService.filteredModel.count === 0)
            return ;

        isClearingAll = true;
    }

    function resetClipboard() {
        isClearingAll = false;
        clipboardView.currentIndex = 0;
        searchField.text = "";
        ClipboardService.refresh();
        searchField.forceActiveFocus();
    }

    implicitWidth: preferredContentWidth
    implicitHeight: searchBarHeight + layoutSpacing + visibleListHeight
    width: parent && parent.width > 0 ? parent.width : implicitWidth
    height: parent && parent.height > 0 ? parent.height : implicitHeight
    Component.onCompleted: {
        resetClipboard();
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: root.layoutSpacing

        Item {
            id: topSearchContainer

            Layout.fillWidth: true
            Layout.preferredHeight: Constants.size4Xl
            visible: !SettingsService.barConvexMode
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: root.visibleListHeight
            clip: true

            GhostEmptyState {
                id: emptyState

                readonly property bool emptyHistory: ClipboardService.model.count === 0

                anchors.centerIn: parent
                width: parent.width
                visible: opacity > 0.001
                opacity: (ClipboardService.filteredModel.count === 0 && !ClipboardService.isDeleting && !root.isClearingAll) ? 1 : 0
                icon: emptyHistory ? "clipboard" : "search"
                description: emptyHistory ? "Copy text or an image to see it here." : "Try another search or clear the filter."
                text: emptyHistory ? "Clipboard is empty" : "No matching items"
                isAnimating: visible

                Behavior on opacity {
                    NumberAnimation {
                        duration: Constants.animFast
                        easing.type: Easing.OutCubic
                    }

                }

            }

            Item {
                id: listContainer

                anchors.fill: parent
                visible: ClipboardService.filteredModel.count > 0 || root.isClearingAll
                opacity: root.isClearingAll ? 0 : 1
                x: root.isClearingAll ? 40 : 0
                scale: root.isClearingAll ? 0.94 : 1
                transformOrigin: Item.Center

                ListView {
                    id: clipboardView

                    anchors.fill: parent
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ClipboardService.filteredModel
                    spacing: root.listSpacing
                    currentIndex: ClipboardService.filteredModel.count > 0 ? 0 : -1
                    highlightResizeDuration: 0
                    highlightMoveDuration: Constants.animFast
                    highlightFollowsCurrentItem: true
                    visible: ClipboardService.filteredModel.count > 0
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Down) {
                            if (SettingsService.barConvexMode && clipboardView.currentIndex === ClipboardService.filteredModel.count - 1) {
                                searchField.forceActiveFocus();
                                clipboardView.currentIndex = -1;
                            } else {
                                clipboardView.currentIndex = Math.min(clipboardView.currentIndex + 1, ClipboardService.filteredModel.count - 1);
                            }
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            if (!SettingsService.barConvexMode && clipboardView.currentIndex === 0) {
                                searchField.forceActiveFocus();
                                clipboardView.currentIndex = -1;
                            } else {
                                clipboardView.currentIndex = Math.max(clipboardView.currentIndex - 1, 0);
                            }
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            let idx = clipboardView.currentIndex;
                            if (idx >= 0) {
                                let item = ClipboardService.filteredModel.get(idx);
                                ClipboardService.copyItem(item.itemId, root.closeWidget);
                                event.accepted = true;
                            }
                        } else if (event.key === Qt.Key_Delete) {
                            let idx = clipboardView.currentIndex;
                            if (idx >= 0 && ClipboardService.filteredModel.count > idx) {
                                let currentDelegate = clipboardView.currentItem;
                                if (currentDelegate && typeof currentDelegate.startDeleteAnimation === "function") {
                                    currentDelegate.startDeleteAnimation();
                                } else {
                                    let item = ClipboardService.filteredModel.get(idx);
                                    ClipboardService.deleteItem(idx, item.fullLine);
                                }
                                event.accepted = true;
                            }
                        } else if (event.key === Qt.Key_Space) {
                            let idx = clipboardView.currentIndex;
                            if (idx >= 0 && idx < ClipboardService.filteredModel.count) {
                                let item = ClipboardService.filteredModel.get(idx);
                                if (item.isImage) {
                                    root.previewImageId = item.itemId;
                                    imagePreview.open();
                                    event.accepted = true;
                                }
                            }
                        }
                    }

                    highlight: Item {
                        width: clipboardView.width
                        height: clipboardView.currentItem ? clipboardView.currentItem.height : root.itemHeight
                        z: 1
                        opacity: (clipboardView.currentItem && clipboardView.currentItem.isDeletingAnim) ? 0 : 1

                        Rectangle {
                            anchors.fill: parent
                            radius: Constants.sizeLg
                            color: Theme.bgAccent
                            border.width: 1
                            border.color: Qt.alpha(Theme.accent, 0.45)
                        }

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Constants.animFast
                            }

                        }

                    }

                    add: Transition {
                        NumberAnimation {
                            properties: "opacity"
                            from: 0
                            to: 1
                            duration: root.isSearching ? 0 : Constants.animFast
                            easing.type: Easing.OutQuint
                        }

                    }

                    populate: Transition {
                        NumberAnimation {
                            properties: "opacity"
                            from: 0
                            to: 1
                            duration: root.isSearching ? 0 : Constants.animFast
                            easing.type: Easing.OutQuint
                        }

                    }

                    delegate: ClipboardItemDelegate {
                        isCurrent: clipboardView.currentIndex === index && index >= 0
                        onCopyRequested: function(reqId) {
                            ClipboardService.copyItem(reqId, root.closeWidget);
                        }
                        onDeleteRequested: function(fullLine) {
                            ClipboardService.deleteItem(index, fullLine);
                        }

                        Binding on itemText {
                            when: model.text !== undefined && model.text !== null
                            value: model.text
                        }

                        Binding on itemId {
                            when: model.itemId !== undefined && model.itemId !== null
                            value: model.itemId
                        }

                        Binding on itemFullLine {
                            when: model.fullLine !== undefined && model.fullLine !== null
                            value: model.fullLine
                        }

                        Binding on isImg {
                            when: model.isImage !== undefined && model.isImage !== null
                            value: model.isImage
                        }

                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AlwaysOff
                        active: true
                    }

                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Math.round(180 * Constants.durationFactor)
                        easing.type: Easing.OutQuad
                    }

                }

                Behavior on x {
                    NumberAnimation {
                        duration: Math.round(180 * Constants.durationFactor)
                        easing.type: Easing.OutCubic
                    }

                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Math.round(180 * Constants.durationFactor)
                        easing.type: Easing.OutCubic
                        onRunningChanged: {
                            if (!running && root.isClearingAll) {
                                ClipboardService.clearHistory();
                                root.isClearingAll = false;
                            }
                        }
                    }

                }

            }

        }

        Item {
            id: bottomSearchContainer

            Layout.fillWidth: true
            Layout.preferredHeight: Constants.size4Xl
            visible: SettingsService.barConvexMode
        }

    }

    RowLayout {
        id: searchRow

        parent: SettingsService.barConvexMode ? bottomSearchContainer : topSearchContainer
        anchors.fill: parent
        spacing: Constants.sizeXs

        ThemedSearchBar {
            id: searchField

            Layout.fillWidth: true
            preferredHeight: Constants.size4Xl
            placeholderText: "Search... (img, url, color, text)"
            statusText: ClipboardService.filteredModel.count + " items"
            onSearchRequested: (text) => {
                return ClipboardService.filterClipboard(text);
            }
            textField.Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Down) {
                    clipboardView.currentIndex = Math.min(clipboardView.currentIndex + 1, ClipboardService.filteredModel.count - 1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up) {
                    clipboardView.currentIndex = Math.max(clipboardView.currentIndex - 1, 0);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    let idx = clipboardView.currentIndex >= 0 ? clipboardView.currentIndex : 0;
                    if (ClipboardService.filteredModel.count > idx) {
                        let item = ClipboardService.filteredModel.get(idx);
                        ClipboardService.copyItem(item.itemId, root.closeWidget);
                        event.accepted = true;
                    }
                } else if (event.key === Qt.Key_Delete) {
                    let idx = clipboardView.currentIndex;
                    if (idx >= 0 && ClipboardService.filteredModel.count > idx) {
                        let currentDelegate = clipboardView.currentItem;
                        if (currentDelegate && typeof currentDelegate.startDeleteAnimation === "function") {
                            currentDelegate.startDeleteAnimation();
                        } else {
                            let item = ClipboardService.filteredModel.get(idx);
                            ClipboardService.deleteItem(idx, item.fullLine);
                        }
                        event.accepted = true;
                    }
                } else if (event.key === Qt.Key_Space) {
                    let idx = clipboardView.currentIndex;
                    if (idx >= 0 && idx < ClipboardService.filteredModel.count) {
                        let item = ClipboardService.filteredModel.get(idx);
                        if (item.isImage) {
                            root.previewImageId = item.itemId;
                            imagePreview.open();
                            event.accepted = true;
                        }
                    }
                } else if (event.key === Qt.Key_Escape) {
                    root.closeWidget();
                    event.accepted = true;
                }
            }
        }

        SvgIconButton {
            icon: "trash"
            iconColor: Theme.accent
            iconSize: Constants.sizeXl
            visible: ClipboardService.filteredModel.count > 0 || root.isClearingAll
            disabled: root.isClearingAll
            onClicked: root.startClearAllAnimation()
        }

    }

    Popup {
        id: imagePreview

        parent: root
        x: 0
        y: 0
        width: root.width
        height: root.height
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape
        onOpened: previewImage.forceActiveFocus()

        background: Rectangle {
            color: Qt.alpha(Theme.opaqueBg, 0.96)
            radius: Constants.sizeLg
            border.width: 1
            border.color: Theme.border
        }

        contentItem: Item {
            Image {
                id: previewImage

                anchors.fill: parent
                anchors.margins: Constants.sizeXl
                source: root.previewImageId ? "file:///tmp/quickshell-clipboard/" + root.previewImageId + ".png" : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
                smooth: true
                mipmap: true
                focus: true
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape || event.key === Qt.Key_Space) {
                        imagePreview.close();
                        event.accepted = true;
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: imagePreview.close()
                }

            }

            SvgIconButton {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Constants.sizeSm
                icon: "x"
                iconColor: Theme.fg
                iconSize: Constants.sizeLg
                onClicked: imagePreview.close()
            }

        }

    }

}
