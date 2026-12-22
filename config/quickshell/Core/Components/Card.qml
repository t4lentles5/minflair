import QtQuick
import qs.Core

Rectangle {
    id: root

    property color backgroundColor: Theme.bgTertiary
    property int contentPadding: Constants.sizeLg
    property int cardRadius: Constants.sizeSm
    property bool interactionPressed: false
    property bool useBorder: true
    property color borderColor: Theme.border
    property int colorAnimationDuration: Constants.animFast
    default property alias content: innerContainer.data

    signal clicked(var mouse)

    border.width: root.useBorder ? 1 : 0
    border.color: root.useBorder ? root.borderColor : "transparent"
    implicitWidth: {
        let maxW = 0;
        for (let i = 0; i < innerContainer.children.length; i++) {
            let child = innerContainer.children[i];
            if (child.visible && child.implicitWidth > maxW)
                maxW = child.implicitWidth;

        }
        return maxW + contentPadding * 2;
    }
    implicitHeight: {
        let maxH = 0;
        for (let i = 0; i < innerContainer.children.length; i++) {
            let child = innerContainer.children[i];
            if (child.visible && child.implicitHeight > maxH)
                maxH = child.implicitHeight;

        }
        return maxH + contentPadding * 2;
    }
    color: root.backgroundColor
    radius: root.cardRadius
    scale: enabled && interactionPressed ? Constants.cardPressedScale : 1

    Item {
        id: innerContainer

        anchors.fill: parent
        anchors.margins: root.contentPadding
    }

    Behavior on scale {
        NumberAnimation {
            duration: root.interactionPressed ? Constants.animUltraFast : Constants.animFast
            easing.type: Easing.OutCubic
        }

    }

    Behavior on color {
        ColorAnimation {
            duration: root.colorAnimationDuration
        }

    }

}
