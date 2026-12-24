import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Core.Services
pragma Singleton

Item {
    id: root

    property var entries: []
    readonly property int historyCount: entries.length
    property alias filteredModel: filteredModel
    property bool isDeleting: false
    property string currentSearchQuery: ""

    function refresh() {
        if (currentSearchQuery)
            filterClipboard("");
        if (!loadClipboardProc.running)
            loadClipboardProc.running = true;
    }

    function loadEntries(output) {
        const limit = SettingsService.clipboardMaxItems;
        const lines = output.split("\n", limit > 0 ? limit : undefined);
        if (lines[lines.length - 1] === "")
            lines.pop();
        if (lines.length === entries.length && lines.every((line, i) => line === entries[i].fullLine))
            return;

        const rows = [];
        for (const line of lines) {
            const tab = line.indexOf("\t");
            if (tab < 1)
                continue;

            const itemId = line.slice(0, tab);
            if (!/^\d+$/.test(itemId))
                continue;

            const text = line.slice(tab + 1);
            const isImage = text.startsWith("[[ binary data") && text.includes("]]");
            const searchText = isImage ? "" : text.toLowerCase();
            const value = searchText.trim();
            const kind = isImage ? "image" : /^https?:\/\//.test(value) ? "url"
                : /^#(?:[0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/.test(value) ? "color" : "text";
            rows.push({itemId, text, fullLine: line, isImage, searchText, kind});
        }
        entries = rows;
        filterClipboard(currentSearchQuery);
    }

    // Preserve unchanged ends of the list and batch edits to the middle.
    function syncModel(rows) {
        let count = filteredModel.count;
        // A new copy often pushes one row out of a full history. Keep the
        // overlapping block instead of replacing every displayed thumbnail.
        if (count && rows.length && rows[0].fullLine !== filteredModel.get(0).fullLine) {
            const first = filteredModel.get(0).fullLine;
            const offset = rows.findIndex(item => item.fullLine === first);
            if (offset > 0 && count > rows.length - offset) {
                filteredModel.remove(rows.length - offset, count - (rows.length - offset));
                count = filteredModel.count;
            }
        }
        const limit = Math.min(count, rows.length);
        let start = 0;
        while (start < limit && filteredModel.get(start).fullLine === rows[start].fullLine)
            start++;

        let tail = 0;
        while (tail < limit - start && filteredModel.get(count - tail - 1).fullLine === rows[rows.length - tail - 1].fullLine)
            tail++;

        if (count > start + tail)
            filteredModel.remove(start, count - start - tail);
        if (rows.length > start + tail)
            filteredModel.insert(start, rows.slice(start, rows.length - tail));
    }

    function filterClipboard(query) {
        currentSearchQuery = query;
        const parts = query.trim().toLowerCase().split(/\s+/);
        const types = {img: "image", image: "image", link: "url", url: "url",
                       color: "color", colour: "color", text: "text"};
        const kind = Object.prototype.hasOwnProperty.call(types, parts[0]) ? types[parts.shift()] : "";
        const needle = parts.join(" ");
        if (!kind && !needle) {
            syncModel(entries);
            return;
        }
        syncModel(entries.filter(item => (!kind || item.kind === kind)
            && (!needle || item.searchText.includes(needle))));
    }

    function copyItem(itemId, closeWidgetCallback) {
        if (!itemId)
            return ;

        // The id is passed as an argument so it can never be parsed as shell code.
        copyProc.command = ["sh", "-c", "cliphist decode \"$1\" | wl-copy", "minflair-clipboard", "" + itemId];
        copyProc.startDetached();
        if (closeWidgetCallback)
            closeWidgetCallback();

    }

    function deleteItem(index, fullLine) {
        if (index < 0 || index >= filteredModel.count)
            return ;

        isDeleting = true;
        deletingResetTimer.restart();
        filteredModel.remove(index);
        entries = entries.filter(item => item.fullLine !== fullLine);
        // The raw cliphist line is passed as an argument and written with printf, so
        // quotes, backslashes or a leading dash can no longer break or inject.
        deleteProc.command = ["sh", "-c", "printf '%s\\n' \"$1\" | cliphist delete", "minflair-clipboard", "" + fullLine];
        deleteProc.startDetached();
    }

    function clearHistory() {
        if (filteredModel.count === 0)
            return ;

        isDeleting = true;
        deletingResetTimer.restart();
        entries = [];
        filteredModel.remove(0, filteredModel.count);
        clearProc.running = false;
        clearProc.running = true;
    }

    ListModel {
        id: filteredModel
    }

    Process {
        id: loadClipboardProc

        command: ["cliphist", "list"]
        onExited: code => root.loadEntries(code === 0 ? clipboardOutput.text : "")
        stdout: StdioCollector {
            id: clipboardOutput
        }

    }

    // Serialize image work and skip rows that left the view while waiting.
    property var imageQueue: []
    property var decoding: null

    function requestImage(image) {
        const request = {image, key: image.requestKey};
        if (image.preview)
            imageQueue.unshift(request);
        else
            imageQueue.push(request);
        Qt.callLater(decodeNext);
    }

    function decodeNext() {
        if (decoding)
            return;

        while (imageQueue.length) {
            const request = imageQueue.shift();
            const image = request.image;
            if (!image || !image.visible || image.requestKey !== request.key || image.source.toString())
                continue;

            decoding = request;
            imageProc.command = ["python3", Quickshell.shellDir + "/Core/Services/scripts/clipboard_image.py",
                image.itemId, String(image.pixelWidth), String(image.pixelHeight), image.preview ? "fit" : "crop"];
            imageProc.running = true;
            return;
        }
    }

    Process {
        id: imageProc

        // Consume each complete image without retaining the last base64 payload
        // in a singleton StdioCollector after the preview is closed.
        stdout: SplitParser {
            onRead: data => {
                const request = root.decoding;
                if (data && request?.image?.visible && request.image.requestKey === request.key)
                    request.image.source = "data:image/png;base64," + data;
            }
        }
        onExited: {
            root.decoding = null;
            Qt.callLater(root.decodeNext);
        }
    }

    Process {
        id: copyProc
    }

    Process {
        id: deleteProc
    }

    Process {
        id: clearProc

        command: ["cliphist", "wipe"]
        onExited: function(exitCode) {
            if (exitCode === 0)
                loadClipboardProc.running = true;

        }
    }

    Timer {
        id: deletingResetTimer

        interval: Math.round(550 * Constants.durationFactor)
        repeat: false
        onTriggered: root.isDeleting = false
    }

}
