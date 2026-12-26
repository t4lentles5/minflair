import QtQuick
import qs.Core

Rectangle {
    id: root

    property var model: []
    property var currentValue
    property bool iconOnly: false
    property var disabledValue: null
    property bool flat: false
    property int buttonWidth: Constants.size4Xl
    property int focusedIndex: -1
    property bool keyboardManaged: false
    readonly property int selectedIndex: model.findIndex(item => item.value === currentValue)
    readonly property Item selectedItem: options.count && selectedIndex >= 0 ? options.itemAt(selectedIndex) : null
    signal activated(var value)

    implicitWidth: row.implicitWidth
    implicitHeight: iconOnly ? Constants.size4Xl : Constants.size3Xl
    radius: iconOnly ? Constants.sizeSm : Constants.sizeXs
    color: flat ? Qt.alpha(Theme.bg, 0) : iconOnly ? Theme.bgSecondary : Theme.bgTertiary
    border.width: iconOnly ? 0 : Constants.hairline
    border.color: Theme.border
    activeFocusOnTab: !keyboardManaged
    onActiveFocusChanged: {
        if (!keyboardManaged)
            focusedIndex = activeFocus ? selectedIndex : -1;
    }
    Keys.onPressed: event => {
        if (keyboardManaged || !model.length)
            return;
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
            const step = event.key === Qt.Key_Left ? -1 : 1;
            for (let i = 1; i <= model.length; i++) {
                const next = (focusedIndex + i * step + model.length) % model.length;
                if (model[next].enabled !== false && model[next].value !== disabledValue) {
                    focusedIndex = next;
                    break;
                }
            }
        } else if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (model[focusedIndex] && model[focusedIndex].enabled !== false && model[focusedIndex].value !== disabledValue)
                activated(model[focusedIndex].value);
        } else {
            return;
        }
        event.accepted = true;
    }

    Rectangle {
        visible: !!root.selectedItem
        x: (root.selectedItem?.x ?? 0) + y
        y: root.flat ? 0 : Constants.size3Xs
        width: Math.max(0, (root.selectedItem?.width ?? 0) - 2 * y)
        height: root.height - 2 * y
        radius: Math.max(0, root.radius - y)
        color: Theme.bgAccent
        Behavior on x { NumberAnimation { duration: Constants.animFast; easing.type: Easing.OutQuart } }
        Behavior on width { NumberAnimation { duration: Constants.animFast; easing.type: Easing.OutQuart } }
    }

    Row {
        id: row
        spacing: root.flat ? Constants.size2Xs : 0

        Repeater {
            id: options
            model: root.model

            delegate: Rectangle {
                id: option
                required property var modelData
                required property int index
                readonly property bool selected: root.currentValue === modelData.value
                readonly property string label: modelData.label ?? modelData.text ?? ""

                enabled: modelData.enabled !== false && modelData.value !== root.disabledValue
                width: root.iconOnly ? root.buttonWidth : Math.max(Constants.size5Xl + Constants.size2Xs + Constants.size3Xs, caption.implicitWidth + Constants.sizeXl)
                height: root.height
                radius: root.radius
                color: hover.hovered && !selected ? Theme.bgSecondary : Qt.alpha(Theme.bg, 0)
                border.width: root.focusedIndex === index ? Constants.hairline : 0
                border.color: Theme.accent
                scale: tap.pressed ? Constants.controlPressedScale : 1
                Behavior on scale { NumberAnimation { duration: Constants.animUltraFast } }
                Behavior on color { ColorAnimation { duration: Constants.animUltraFast } }

                SvgIcon {
                    visible: root.iconOnly
                    anchors.centerIn: parent
                    flat: true
                    icon: option.modelData.icon ?? ""
                    iconSize: Constants.sizeXl
                    iconColor: !option.enabled ? Theme.muted : option.selected ? Theme.accent : hover.hovered ? Theme.fg : Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
                    Behavior on iconColor { ColorAnimation { duration: Constants.animFast } }
                }

                ThemedText {
                    id: caption
                    visible: !root.iconOnly
                    anchors.centerIn: parent
                    text: option.label
                    customSize: Constants.captionSize
                    font.bold: option.selected
                    color: option.selected || hover.hovered ? Theme.fg : Theme.muted
                    Behavior on color { ColorAnimation { duration: Constants.animFast } }
                }

                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    id: tap
                    onTapped: {
                        if (!option.selected || root.keyboardManaged)
                            root.activated(option.modelData.value);
                    }
                }
                ThemedTooltip { squareCorners: root.radius === 0; text: option.label; visible: root.iconOnly && hover.hovered }
            }
        }
    }
}
