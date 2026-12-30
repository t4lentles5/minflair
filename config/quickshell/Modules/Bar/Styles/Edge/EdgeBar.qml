import QtQuick
import qs.Core
import qs.Modules.Bar
import qs.Modules.Bar.Components
import qs.Modules.Bar.Styles.Convex

ConvexDrawerShape {
    id: root

    property var notificationService: null
    property var mainPanelWidget: null
    property var controlCenterWidget: null
    property var notificationsCenterWidget: null
    property bool panelsEnabled: true
    readonly property string activeBarStyle: "edge"
    readonly property int centerHeight: Constants.size4Xl
    readonly property var blurShape: null

    edge: Qt.TopEdge
    cornerRadius: BarStyleConfig.edgeBarRadius

    BarLeftSection {
        id: leftSection

        anchors.left: parent.left
        mainBar: root
        mainPanelWidget: root.mainPanelWidget
        notificationService: root.notificationService
        contentMargin: root.cornerRadius + Constants.sizeSm
        sidePadding: root.cornerRadius + Constants.size2Xl
    }

    BarCenterSection {
        mainBar: root
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(leftSection.width, Math.min((root.width - width) / 2, rightSection.x - width))
    }

    BarRightSection {
        id: rightSection

        anchors.right: parent.right
        mainBar: root
        notificationService: root.notificationService
        controlCenterWidget: root.controlCenterWidget
        notificationsCenterWidget: root.notificationsCenterWidget
        contentMargin: root.cornerRadius + Constants.sizeSm
        sidePadding: root.cornerRadius + Constants.size2Xl
    }

}
