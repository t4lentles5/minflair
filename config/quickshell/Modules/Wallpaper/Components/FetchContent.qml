import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

ColumnLayout {
    id: root

    required property string style
    required property bool showPalette
    required property string uptimeText
    readonly property var fields: {
        const rows = [{
            "label": "Kernel",
            "value": SystemStats.kernel
        }, {
            "label": "Uptime",
            "value": uptimeText
        }];
        if (style !== "Minimal") {
            rows.splice(1, 0, {
                "label": "WM",
                "value": SystemStats.wm
            });
            rows.push({
                "label": "Packages",
                "value": SystemStats.packages
            });
        }
        if (style === "Detailed")
            rows.push({
                "label": "Shell",
                "value": SystemStats.shell
            }, {
                "label": "CPU",
                "value": SystemStats.cpuModel
            }, {
                "label": "RAM",
                "value": SystemStats.memTotal
            });

        return rows;
    }

    width: (style === "Detailed" ? 360 : 300) * SettingsService.fontScale
    spacing: Constants.sizeXs

    RowLayout {
        Layout.fillWidth: true
        spacing: Constants.sizeXs

        SvgIcon {
            icon: "terminal-2"
            iconSize: Constants.sizeXl
            iconColor: Theme.accent
            flat: true
        }

        ThemedText {
            Layout.fillWidth: true
            text: SystemStats.osName
            customSize: Constants.sizeLg
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Row {
            visible: root.showPalette
            spacing: 4

            Repeater {
                model: [Theme.fg, Theme.muted, Theme.accent, Theme.accentComplementary]

                Rectangle {
                    required property color modelData

                    width: Constants.sizeXs
                    height: width
                    radius: width / 2
                    color: modelData
                }

            }

        }

    }

    Repeater {
        model: root.fields

        RowLayout {
            required property var modelData

            Layout.fillWidth: true

            ThemedText {
                text: parent.modelData.label
                customSize: Constants.sizeMd
                font.weight: Font.Medium
            }

            ThemedText {
                Layout.fillWidth: true
                text: parent.modelData.value || "—"
                horizontalAlignment: Text.AlignRight
                customSize: Constants.sizeMd
                elide: Text.ElideRight
            }

        }

    }

}
