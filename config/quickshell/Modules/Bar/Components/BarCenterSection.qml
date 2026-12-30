import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Bar
import qs.Modules.Bar.Components
import qs.Modules.Bar.Styles.Island

AnimatedBarItem {
    id: root

    property QtObject mainBar: null

    shouldShow: (slot1 && slot1.shouldShow) || (slot2 && slot2.shouldShow)
    targetWidth: {
        let w1 = (slot1 && slot1.shouldShow) ? slot1.targetWidth : 0;
        let w2 = (slot2 && slot2.shouldShow) ? slot2.targetWidth : 0;
        let hasDivider = (slot1 && slot1.shouldShow) && (slot2 && slot2.shouldShow);
        let spacing = hasDivider ? centerRow.spacing * 2 : (w1 > 0 && w2 > 0 ? centerRow.spacing : 0);
        let divW = hasDivider ? 1 : 0;
        return w1 + w2 + spacing + divW;
    }

    RowLayout {
        id: centerRow

        anchors.centerIn: parent
        spacing: Constants.sizeXs

        BarWidgetLoader {
            id: slot1

            widgetType: "clock"
            mainBar: root.mainBar
            isCenterSlot: true
            animateTransitions: false
        }

        Divider {
            id: centerDivider

            vertical: true
            visible: (slot1 && slot1.shouldShow) && (slot2 && slot2.shouldShow)
            opacity: visible ? 1 : 0
            Layout.fillHeight: false
            Layout.preferredHeight: Constants.sizeLg
            Layout.preferredWidth: visible ? 1 : 0
            Layout.alignment: Qt.AlignVCenter
        }

        IslandMediaArt {
            id: slot2

            readonly property bool shouldShow: MprisService.hasTrack
            readonly property real targetWidth: MprisService.isPlaying ? BarStyleConfig.barMediaWidth : Constants.sizeXl

            visible: shouldShow
            showMedia: true
            implicitWidth: targetWidth
            implicitHeight: Constants.sizeXl
        }

    }

}
