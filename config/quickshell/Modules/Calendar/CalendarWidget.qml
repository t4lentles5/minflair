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
    readonly property int firstColumn: (new Date(viewYear, viewMonth, 1).getDay() - Qt.locale().firstDayOfWeek + 7) % 7
    readonly property int daysInMonth: new Date(viewYear, viewMonth + 1, 0).getDate()
    readonly property int weekCount: Math.ceil((firstColumn + daysInMonth) / 7)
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
        grid.opacity = Constants.secondaryTextOpacity;
        gridTranslate.x = navigationDirection * Constants.size3Xl;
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

            Rectangle {
                visible: !root.isCurrentMonth
                implicitHeight: Constants.size3Xl
                implicitWidth: todayText.implicitWidth + Constants.sizeXl
                radius: height / 2
                color: todayHover.hovered ? Theme.bgAccent : Theme.bgSecondary

                ThemedText {
                    id: todayText

                    anchors.centerIn: parent
                    text: "Today"
                    font.weight: Font.Medium
                }

                HoverHandler {
                    id: todayHover

                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.goToToday()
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

                delegate: SvgIconButton {
                    required property var modelData

                    padding: Constants.sizeXs
                    icon: modelData.icon
                    hoverColor: Theme.accent
                    onClicked: root.shiftMonth(modelData.delta)
                }

            }

        }

        DayOfWeekRow {
            Layout.fillWidth: true
            spacing: 0
            locale: Qt.locale()

            delegate: ThemedText {
                text: model.shortName
                horizontalAlignment: Text.AlignHCenter
                customSize: Constants.captionSize
                font.bold: true
                color: Qt.alpha(Theme.fg, Constants.secondaryIconOpacity)
            }

        }

        GridLayout {
            id: grid

            Layout.fillWidth: true
            columns: 7
            columnSpacing: 0
            rowSpacing: Constants.size2Xs
            uniformCellWidths: true

            Repeater {
                model: root.weekCount * 7

                delegate: Item {
                    id: cell

                    required property int index
                    readonly property date date: new Date(root.viewYear, root.viewMonth, index - root.firstColumn + 1, 12)
                    readonly property bool inMonth: date.getMonth() === root.viewMonth
                    readonly property bool isToday: date.toDateString() === root.today.toDateString()

                    Layout.fillWidth: true
                    implicitHeight: Constants.size3Xl + Constants.size2Xs

                    HoverHandler {
                        id: dayHover
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height)
                        height: width
                        radius: width / 2
                        color: dayHover.hovered ? Theme.bgSecondary : Qt.alpha(Theme.bg, 0)
                        gradient: cell.isToday ? todayGradient : null
                        rotation: -45
                        antialiasing: true

                        Gradient {
                            id: todayGradient

                            GradientStop {
                                position: 0
                                color: Theme.accent
                            }

                            GradientStop {
                                position: 1
                                color: Theme.accentComplementary
                            }

                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: Constants.animFast
                            }

                        }

                    }

                    ThemedText {
                        anchors.centerIn: parent
                        text: cell.date.getDate()
                        font.bold: cell.isToday
                        color: cell.isToday ? Theme.opaqueBg : cell.inMonth ? Theme.fg : Theme.muted
                    }

                }

            }

            transform: Translate {
                id: gridTranslate
            }

        }

    }

}
