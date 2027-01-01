import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Modules.Dashboard

DesktopWidgetFrame {
    id: root

    readonly property string style: appearance.style ?? "Classic"
    readonly property bool ready: DashboardWeather.temperature !== ""
    property bool registered: false

    function setActive(active) {
        if (registered === active)
            return ;

        registered = active;
        DashboardWeather.desktopConsumers += active ? 1 : -1;
    }

    Component.onCompleted: setActive(visible)
    onVisibleChanged: setActive(visible)
    Component.onDestruction: setActive(false)
    appearance: SettingsService.desktopWeatherAppearance
    defaultPosition: preset(0.02139, 0.482599, 408, 163)
    position: SettingsService.desktopWeatherPositions[output]
    followContentRatio: true
    naturalWidth: content.width + 2 * Constants.panelCardPadding
    naturalHeight: content.implicitHeight + 2 * Constants.panelCardPadding

    ColumnLayout {
        id: content

        anchors.centerIn: parent
        width: (root.ready && root.style === "Minimal" ? 230 : 320) * SettingsService.fontScale
        spacing: Constants.sizeSm
        scale: Math.min(root.width / root.naturalWidth, root.height / root.naturalHeight)

        RowLayout {
            Layout.fillWidth: true
            spacing: Constants.sizeSm

            SvgIcon {
                icon: DashboardWeather.icon || "cloud"
                iconSize: root.style === "Minimal" ? Constants.size2Xl : Constants.size4Xl
                iconColor: Theme.accent
                flat: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Constants.size2Xs

                ThemedText {
                    Layout.fillWidth: true
                    text: DashboardWeather.city || "Weather"
                    customSize: Constants.sizeLg
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                ThemedText {
                    Layout.fillWidth: true
                    visible: !root.ready || (root.style !== "Minimal" && text !== "")
                    wrapMode: Text.WordWrap
                    opacity: Constants.secondaryTextOpacity
                    text: {
                        if (!DashboardWeather.configured)
                            return "Choose a city in Settings → Integrations → Weather.";

                        if (!root.ready)
                            return DashboardWeather.nextRefresh ? "Weather unavailable" : "Loading weather…";

                        const details = [];
                        if (Number.isFinite(DashboardWeather.apparent))
                            details.push("Feels like " + DashboardWeather.formatTemperature(DashboardWeather.apparent, false));

                        if (Number.isFinite(DashboardWeather.humidity))
                            details.push("Humidity " + DashboardWeather.humidity + "%");

                        return details.join("  ·  ");
                    }
                }

            }

            ThemedText {
                visible: root.ready
                text: DashboardWeather.temperature
                customSize: root.style === "Minimal" ? Constants.sizeXl : Constants.size2Xl
                font.weight: Font.DemiBold
            }

        }

        RowLayout {
            visible: root.ready && root.style === "Detailed" && DashboardWeather.forecast.length > 0
            Layout.fillWidth: true
            spacing: Constants.sizeXs

            Repeater {
                model: DashboardWeather.forecast

                ColumnLayout {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Constants.size2Xs

                    ThemedText {
                        Layout.alignment: Qt.AlignHCenter
                        text: parent.modelData.day
                        font.weight: Font.Medium
                    }

                    SvgIcon {
                        Layout.alignment: Qt.AlignHCenter
                        icon: parent.modelData.icon
                        iconSize: Constants.sizeXl
                        iconColor: Theme.accent
                        flat: true
                    }

                    ThemedText {
                        Layout.alignment: Qt.AlignHCenter
                        text: DashboardWeather.formatTemperature(parent.modelData.high, false) + " / " + DashboardWeather.formatTemperature(parent.modelData.low, false)
                    }

                }

            }

        }

    }

}
