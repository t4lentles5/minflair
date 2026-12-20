import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Core.Components
import qs.Core.Services

ProfileCard {
    id: root

    onImageClicked: {
        AppState.pendingSettingsTab = AppState.profileSettingsTab;
        AppState.closeWidget("dashboard");
        AppState.openWidget("minflair_settings");
    }

    trailing: RowLayout {
        visible: DashboardWeather.temperature !== ""
        spacing: Constants.sizeXs

        Item {
            visible: DashboardWeather.icon !== ""
            implicitWidth: weatherMask.implicitWidth
            implicitHeight: weatherMask.implicitHeight

            SvgIcon {
                id: weatherMask

                visible: false
                layer.enabled: true
                icon: DashboardWeather.icon
                flat: true
                iconSize: Constants.size3Xl
                useOriginalColors: true
            }

            Item {
                anchors.fill: parent
                clip: true
                layer.enabled: true

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * Math.SQRT2
                    height: width
                    rotation: -45

                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: Theme.accent
                        }

                        GradientStop {
                            position: 1
                            color: Theme.accentComplementary
                        }

                    }

                }

                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: weatherMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }

            }

        }

        ColumnLayout {
            spacing: Constants.size3Xs

            ThemedText {
                Layout.alignment: Qt.AlignRight
                text: DashboardWeather.temperature
                font.bold: true
                customSize: Constants.sizeLg
            }

            ThemedText {
                Layout.alignment: Qt.AlignRight
                Layout.maximumWidth: Math.floor(root.width * 0.28)
                elide: Text.ElideRight
                text: DashboardWeather.city
                color: Qt.alpha(Theme.fg, Constants.secondaryTextOpacity)
            }

        }

        TapHandler {
            onTapped: Qt.openUrlExternally("https://open-meteo.com/")
        }

        HoverHandler {
            id: weatherHover

            cursorShape: Qt.PointingHandCursor
        }

        ThemedTooltip {
            visible: weatherHover.hovered
            text: "Weather by Open-Meteo ↗"
        }

    }

}
