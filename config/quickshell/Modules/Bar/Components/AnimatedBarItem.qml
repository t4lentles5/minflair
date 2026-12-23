import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Services

Item {
    id: root

    required property bool shouldShow
    required property real targetWidth
    property bool animateTransitions: true

    implicitWidth: shouldShow ? targetWidth : 0
    implicitHeight: SettingsService.barWidgetHeight
    width: Layout.preferredWidth >= 0 ? Layout.preferredWidth : implicitWidth
    height: Layout.preferredHeight >= 0 ? Layout.preferredHeight : implicitHeight
    visible: (opacity > 0.001) && (Layout.preferredWidth > 0.5)
    clip: state !== "visible"
    Layout.alignment: Qt.AlignVCenter
    Layout.preferredHeight: SettingsService.barWidgetHeight
    state: (shouldShow && targetWidth > 0.5) ? "visible" : "hidden"
    states: [
        State {
            name: "visible"

            PropertyChanges {
                target: root
                Layout.preferredWidth: root.targetWidth
                opacity: 1
            }

        },
        State {
            name: "hidden"

            PropertyChanges {
                target: root
                Layout.preferredWidth: 0
                opacity: 0
            }

        }
    ]
    transitions: [
        Transition {
            NumberAnimation {
                properties: "Layout.preferredWidth,opacity"
                duration: root.animateTransitions ? Constants.animNormal : 0
                easing.type: Easing.OutCubic
            }

        }
    ]
}
