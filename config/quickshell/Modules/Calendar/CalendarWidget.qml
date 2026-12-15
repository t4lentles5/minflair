import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Item {
    id: root

    property var widget: null
    property real calendarWidth: 320
    readonly property bool isVisibleOnScreen: visible && (widget !== null && widget.isOpen !== undefined ? widget.isOpen : true)
    readonly property var today: SystemInfoService.currentTime
    property int viewMonth: new Date().getMonth()
    property int viewYear: new Date().getFullYear()
    property int navigationDirection: 1
    readonly property bool isCurrentMonth: viewMonth === today.getMonth() && viewYear === today.getFullYear()

    function shiftMonth(delta) {
        let m = viewMonth + delta;
        let y = viewYear;
        while (m < 0) {
            m += 12;
            y--;
        }
        while (m > 11) {
            m -= 12;
            y++;
        }
        setView(m, y, delta);
    }

    function goToToday() {
        const d = new Date();
        const target = d.getFullYear() * 12 + d.getMonth();
        const current = viewYear * 12 + viewMonth;
        if (target !== current)
            setView(d.getMonth(), d.getFullYear(), target > current ? 1 : -1);

    }

    function setView(month, year, direction, animate = true) {
        navigationDirection = direction;
        viewMonth = month;
        viewYear = year;
        if (animate) {
            animateGrid();
        } else {
            gridTransition.stop();
            grid.opacity = 1;
            gridTranslate.x = 0;
        }
    }

    function animateGrid() {
        if (!isVisibleOnScreen || Constants.animNormal <= 0) {
            gridTransition.stop();
            grid.opacity = 1;
            gridTranslate.x = 0;
            return ;
        }
        gridTransition.stop();
        grid.opacity = 0.45;
        gridTranslate.x = navigationDirection * 18;
        gridTransition.start();
    }

    onIsVisibleOnScreenChanged: {
        if (isVisibleOnScreen)
            setView(new Date().getMonth(), new Date().getFullYear(), 1, false);

    }
    implicitWidth: calendarWidth
    implicitHeight: mainColumn.implicitHeight
    width: implicitWidth
    height: implicitHeight

    ParallelAnimation {
        id: gridTransition

        onStopped: {
            grid.opacity = 1;
            gridTranslate.x = 0;
        }

        NumberAnimation {
            target: grid
            property: "opacity"
            to: 1
            duration: Constants.animNormal
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: gridTranslate
            property: "x"
            to: 0
            duration: Constants.animNormal
            easing.type: Easing.OutCubic
        }

    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            return root.shiftMonth(event.angleDelta.y > 0 ? -1 : 1);
        }
    }

    ColumnLayout {
        id: mainColumn

        anchors.fill: parent
        spacing: Constants.sizeMd

        RowLayout {
            Layout.fillWidth: true
            spacing: Constants.sizeXs

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Constants.size3Xl

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: !root.isCurrentMonth
                    onClicked: root.goToToday()
                }

                RowLayout {
                    anchors.fill: parent
                    spacing: Constants.sizeXs

                    ThemedText {
                        id: monthLabel

                        Layout.preferredWidth: Math.min(Math.ceil(implicitWidth) + 1, Math.max(0, parent.width - yearLabel.implicitWidth - Constants.sizeXs))
                        text: Qt.locale().monthName(root.viewMonth)
                        font.bold: true
                        customSize: Constants.sizeLg
                        color: Theme.fg
                        elide: Text.ElideRight
                    }

                    ThemedText {
                        id: yearLabel

                        Layout.alignment: Qt.AlignVCenter
                        text: root.viewYear
                        customSize: Constants.sizeSm
                        color: Theme.muted
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                    }

                }

            }

            Repeater {
                model: [{
                    "icon": "chevron-left",
                    "delta": -1
                }, {
                    "icon": "chevron-right",
                    "delta": 1
                }]

                delegate: Rectangle {
                    required property var modelData

                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: Constants.sizeXs
                    color: navArea.containsMouse ? Theme.bgSecondary : "transparent"

                    SvgIcon {
                        anchors.centerIn: parent
                        icon: modelData.icon
                        iconColor: Theme.muted
                        iconSize: Constants.sizeLg
                        flat: true
                    }

                    MouseArea {
                        id: navArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.shiftMonth(modelData.delta)
                    }

                }

            }

        }

        DayOfWeekRow {
            Layout.fillWidth: true
            locale: Qt.locale()

            delegate: ThemedText {
                text: model.shortName
                horizontalAlignment: Text.AlignHCenter
                customSize: Constants.sizeXs + 2
                font.bold: true
                color: (model.dayOfWeek === 0 || model.dayOfWeek === 6) ? Theme.fg : Theme.muted
            }

        }

        MonthGrid {
            id: grid

            Layout.fillWidth: true
            month: root.viewMonth
            year: root.viewYear
            locale: Qt.locale()

            transform: Translate {
                id: gridTranslate
            }

            delegate: Item {
                id: cell

                readonly property bool inMonth: model.month === root.viewMonth
                readonly property bool isToday: model.day === root.today.getDate() && model.month === root.today.getMonth() && model.year === root.today.getFullYear()
                readonly property bool isWeekend: model.dayOfWeek === 0 || model.dayOfWeek === 6

                implicitWidth: 40
                implicitHeight: 36

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height)
                    height: width
                    radius: width / 2
                    color: cell.isToday ? Theme.accent : "transparent"
                }

                ThemedText {
                    anchors.centerIn: parent
                    text: model.day
                    customSize: Constants.sizeSm
                    font.bold: cell.isToday
                    opacity: cell.inMonth ? (cell.isWeekend ? 0.75 : 1) : 0.3
                    color: cell.isToday ? Theme.bg : Theme.fg
                }

            }

        }

    }

}
