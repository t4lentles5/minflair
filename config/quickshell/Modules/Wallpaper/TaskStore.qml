import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    readonly property ListModel
    tasks: ListModel {
    }

    property int completed: 0
    property bool ready: false
    property bool failed: false

    function add(value) {
        const title = value.trim();
        if (!ready || !title)
            return false;

        tasks.insert(0, {
            "title": title,
            "done": false
        });
        save();
        return true;
    }

    function toggle(index) {
        const done = !tasks.get(index).done;
        tasks.setProperty(index, "done", done);
        completed += done ? 1 : -1;
        save();
    }

    function remove(index) {
        if (tasks.get(index).done)
            completed--;

        tasks.remove(index);
        save();
    }

    function save() {
        const lines = [];
        for (let i = 0; i < tasks.count; i++) {
            const task = tasks.get(i);
            lines.push((task.done ? "- [x] " : "- [ ] ") + task.title);
        }
        file.setText(lines.join("\n"));
    }

    function loadTasks(content) {
        for (const line of content.split("\n")) {
            const match = /^- \[([ xX])\] (.+)$/.exec(line);
            const title = (match ? match[2] : line).trim();
            if (!title)
                continue;

            const done = !!match && match[1] !== " ";
            root.tasks.append({
                "title": title,
                "done": done
            });
            if (done)
                root.completed++;

        }
        root.ready = true;
    }

    FileView {
        id: file

        path: Quickshell.dataPath("tasks.txt")
        printErrors: false
        atomicWrites: true
        onLoaded: root.loadTasks(text())
        onLoadFailed: (error) => {
            root.ready = error === FileViewError.FileNotFound;
            root.failed = !root.ready;
        }
        onSaveFailed: root.failed = true
        onSaved: root.failed = false
    }

}
