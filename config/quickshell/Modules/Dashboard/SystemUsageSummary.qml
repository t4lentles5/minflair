import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

Card {
    id: root

    readonly property var disk: SystemStats.disks.find(d => d.mount === SystemStats.selectedDiskMount)
        ?? SystemStats.disks.find(d => d.mount === "/") ?? SystemStats.disks[0]
    readonly property var gpu: SystemStats.gpus.find(g => g.pci === SystemStats.selectedGpuPci)
        ?? SystemStats.gpus[0]

    function temperature(raw) {
        const value = parseFloat(raw);
        return Number.isFinite(value) ? Math.round(value * 10) / 10 + "°C" : "—";
    }

    implicitHeight: meters.implicitHeight + contentPadding * 2
    cardRadius: Constants.panelCardRadius
    contentPadding: Constants.panelCardPadding

    RowLayout {
        id: meters

        anchors.fill: parent
        uniformCellSizes: true
        spacing: Constants.sizeXs

        Meter {
            label: "CPU"
            usage: Math.round(SystemStats.cpuUsage)
            details: SystemStats.cpuModel + "\n" + root.temperature(SystemStats.cpuTemp) + " · " + SystemStats.cpuFreq + " · " + SystemStats.cpuCores
        }

        Meter {
            label: "RAM"
            usage: SystemStats.memTotalGib > 0 ? Math.round(SystemStats.memUsage) : -1
            details: usage >= 0 ? SystemStats.memUsed.toFixed(1) + " / " + SystemStats.memTotalGib.toFixed(1) + " GiB" : "—"
        }

        Meter {
            visible: SystemStats.hasGpu
            label: "GPU"
            usage: Math.round(root.gpu?.usage ?? SystemStats.gpuUsage)
            details: {
                const vram = root.gpu?.vram ?? SystemStats.gpuVram;
                const memory = vram && vram !== "GPU Active" && vram !== "None" ? " · " + vram : "";
                return (root.gpu?.name ?? SystemStats.gpuName) + "\n" + root.temperature(root.gpu?.temp ?? SystemStats.gpuTemp) + memory;
            }
            selectedKey: root.gpu?.pci ?? ""
            options: SystemStats.gpus.map(g => ({
                key: g.pci,
                title: g.name + (SystemStats.gpus.some(other => other.name === g.name && other.pci !== g.pci) ? " · " + g.pci : "")
            }))
            onChosen: key => SystemStats.selectedGpuPci = key
        }

        Meter {
            label: "Disk"
            usage: root.disk?.totalGib > 0 ? Math.round(root.disk.usage) : -1
            details: root.disk ? root.disk.name + " · " + root.disk.mount + "\n" + root.disk.sizeText : "—"
            selectedKey: root.disk?.mount ?? ""
            options: SystemStats.disks.map(d => ({key: d.mount, title: d.name + " · " + d.mount}))
            onChosen: key => SystemStats.selectedDiskMount = key
        }
    }

    component Meter: Item {
        id: meter

        readonly property int scaleSteps: 20
        readonly property real inactiveOpacity: 0.14

        required property string label
        required property string details
        required property int usage
        property var options: []
        property string selectedKey: ""
        readonly property bool selectable: options.length > 1
        readonly property bool active: hover.hovered || menu.visible
        signal chosen(string key)

        onChosen: {
            if (visible && Constants.durationFactor > 0)
                deviceChange.restart();
        }

        NumberAnimation {
            id: deviceChange

            target: gauge
            property: "scale"
            from: Constants.controlPressedScale
            to: 1
            duration: Constants.animNormal
            easing.type: Easing.OutCubic
        }

        Layout.fillWidth: true
        implicitWidth: gauge.width + 2 * Constants.sizeXs
        implicitHeight: caption.y + caption.implicitHeight

        ProgressRing {
            id: gauge

            anchors.horizontalCenter: parent.horizontalCenter
            y: Constants.sizeXs
            diameter: Constants.size5Xl + Constants.sizeXs
            endColor: Theme.accentComplementary
            sweep: 250
            start: -90 - sweep / 2
            thickness: Constants.size2Xs
            trackColor: meter.active ? Theme.bgAccent : Qt.alpha(Theme.fg, meter.inactiveOpacity)
            progress: Math.max(0, Math.min(100, meter.usage)) / 100

            Behavior on progress {
                enabled: meter.visible && meter.usage >= 0 && Constants.durationFactor > 0
                NumberAnimation {
                    duration: Constants.animSlow
                    easing.type: Easing.InOutSine
                }
            }

            Repeater {
                model: meter.scaleSteps + 1

                Rectangle {
                    required property int index
                    readonly property real fraction: index / meter.scaleSteps
                    readonly property bool major: index % (meter.scaleSteps / 4) === 0

                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -Constants.sizeXs
                    width: major ? Constants.size3Xs : Constants.hairline
                    height: major ? Constants.size2Xs + Constants.size3Xs : Constants.size2Xs
                    radius: width / 2
                    antialiasing: true
                    color: gauge.progress > 0 && fraction <= gauge.progress
                        ? Qt.tint(gauge.accentColor, Qt.alpha(gauge.endColor, fraction))
                        : Qt.alpha(Theme.fg, major ? Constants.secondaryTextOpacity : meter.inactiveOpacity)
                    Behavior on color {
                        enabled: meter.visible && Constants.durationFactor > 0
                        ColorAnimation { duration: Constants.animUltraFast }
                    }

                    transform: Rotation {
                        origin.x: width / 2
                        origin.y: gauge.height / 2 + Constants.sizeXs
                        angle: (fraction - 0.5) * gauge.sweep
                    }
                }
            }

            ThemedText {
                anchors.centerIn: parent
                width: gauge.width - 2 * gauge.thickness - Constants.size2Xs
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: Constants.captionSize
                text: meter.usage < 0 ? "—" : Math.round(gauge.progress * 100) + "%"
                customSize: Constants.sizeMd
                font.bold: true
            }
        }

        RowLayout {
            id: caption

            anchors.top: gauge.bottom
            anchors.topMargin: -Constants.sizeXs
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Constants.size3Xs

            ThemedText {
                text: meter.label
                color: meter.active ? Theme.accent : Theme.fg
            }

            SvgIcon {
                visible: meter.selectable
                flat: true
                iconSize: Constants.sizeSm
                icon: menu.visible ? "chevron-up" : "chevron-down"
                iconColor: meter.active ? Theme.accent : Theme.muted
            }
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        ThemedTooltip {
            visible: hover.hovered && !menu.visible
            text: meter.details
        }

        TapHandler {
            enabled: meter.selectable
            onTapped: {
                // Keep the list stable while the collector refreshes usage values.
                choices.model = meter.options;
                menu.open();
                choices.currentIndex = meter.options.findIndex(item => item.key === meter.selectedKey);
                choices.positionViewAtIndex(choices.currentIndex, ListView.Contain);
            }
        }

        Popup {
            id: menu

            x: meter.width - width
            y: meter.height + Constants.size2Xs
            margins: Constants.sizeXs
            width: Constants.size5Xl * 6
            padding: Constants.size2Xs
            height: Math.min(4, choices.count) * Constants.size4Xl + 2 * padding
            focus: true
            background: Rectangle {
                color: Theme.opaqueBg
                radius: Constants.sizeSm
                border.color: Theme.border
            }

            contentItem: ListView {
                id: choices

                clip: true
                focus: true
                ScrollIndicator.vertical: ScrollIndicator {}
                Keys.onReturnPressed: currentItem?.click()
                delegate: ItemDelegate {
                    id: choice

                    required property var modelData
                    width: ListView.view.width
                    height: Constants.size4Xl
                    onClicked: {
                        meter.chosen(modelData.key);
                        menu.close();
                    }
                    background: Rectangle {
                        radius: Constants.sizeXs
                        color: choice.hovered || choice.ListView.isCurrentItem ? Theme.bgSecondary : Qt.alpha(Theme.bg, 0)
                    }
                    contentItem: ThemedText {
                        text: choice.modelData.title
                        elide: Text.ElideMiddle
                        verticalAlignment: Text.AlignVCenter
                        color: choice.modelData.key === meter.selectedKey ? Theme.accent : Theme.fg
                    }
                    ThemedTooltip {
                        visible: choice.hovered && choice.contentItem.truncated
                        text: choice.modelData.title
                    }
                }
            }
        }
    }
}
