import QtQuick

MouseArea {
    required property var editor
    anchors.fill: parent
    preventStealing: true
    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    property point grab
    onPressed: mouse => {
        editor.selected = parent;
        grab = Qt.point(mouse.x, mouse.y);
    }
    onPositionChanged: mouse => {
        if (!pressed)
            return;
        const p = mapToItem(parent.parent, mouse.x, mouse.y);
        editor.moveWidget(p.x - grab.x, p.y - grab.y, mouse.modifiers & Qt.ShiftModifier);
    }
}
