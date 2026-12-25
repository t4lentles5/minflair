import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Core.Components
import qs.Core.Services
import qs.Core.Windows
import qs.Modules.Settings.AudioSettings
import qs.Modules.Settings.BarSettings
import qs.Modules.Settings.Components
import qs.Modules.Settings.EffectsSettings
import qs.Modules.Settings.InputAndClipboardSettings
import qs.Modules.Settings.IntegrationsSettings
import qs.Modules.Settings.MouseSettings
import qs.Modules.Settings.PersonalizationSettings
import qs.Modules.Settings.ProfileSettings
import qs.Modules.Settings.SystemInfo
import qs.Modules.Settings.WallpaperSettings
import qs.Modules.Settings.WindowSettings

AppWindow {
    id: root

    property var pageComponents: [personalizationComp, barSettingsComp, effectsComp, windowComp, integrationsComp, mouseComp, inputAndClipboardComp, systemInfoComp, wallpaperComp, audioComp, null]
    property int activeTab: navOrder[0]
    readonly property var navOrder: [AppState.profileSettingsTab, 0, 8, 1, 2, 3, 5, 9, 6, 4, 7]
    readonly property var tabMetadata: ({
        "10": {
            "icon": "profile",
            "category": "Desktop",
            "title": "Profile",
            "subtitle": "Display name, username, bio, avatar, profile photo and banner"
        },
        "0": {
            "icon": "color-palette",
            "category": "Desktop",
            "title": "Appearance",
            "subtitle": "Themes, dynamic colors, and system typography"
        },
        "1": {
            "icon": "bar",
            "category": "Desktop",
            "title": "Desktop Bar",
            "subtitle": "Configure widgets, layout, style, and bar visibility"
        },
        "2": {
            "icon": "sparkles",
            "category": "Desktop",
            "title": "Visual Effects",
            "subtitle": "Blur, opacity, window animations, and shadow effects"
        },
        "3": {
            "icon": "monitor",
            "category": "Desktop",
            "title": "Windows & Display",
            "subtitle": CompositorService.isNiri ? "Window borders, gaps, and monitor settings" : "Window rules, borders, gaps, and monitor arrangements"
        },
        "4": {
            "icon": "apps",
            "category": "Management",
            "title": "Integrations & Apps",
            "subtitle": "Default applications, quotes, and GitHub status"
        },
        "5": {
            "icon": "cursor",
            "category": "Input & Hardware",
            "title": "Mouse & Touchpad",
            "subtitle": "Cursor speed, acceleration, scrolling, and touchpad gestures"
        },
        "6": {
            "icon": "keyboard",
            "category": "Input & Hardware",
            "title": "Keyboard & Clipboard",
            "subtitle": "Keyboard layouts, repeat delay, and clipboard history"
        },
        "7": {
            "icon": "info",
            "category": "About",
            "title": "About System",
            "subtitle": "Hardware specifications, kernel, and software environment"
        },
        "9": {
            "icon": "volume",
            "category": "Input & Hardware",
            "title": "Audio",
            "subtitle": "Output, input, and application volumes"
        },
        "8": {
            "icon": "picture",
            "category": "Desktop",
            "title": "Wallpaper",
            "subtitle": "Screen crop preview, scaling modes, transitions, and shuffle"
        }
    })
    readonly property var currentTabMeta: tabMetadata[activeTab] || tabMetadata[navOrder[0]]

    searchInput: sidebar.searchField.textField
    widgetId: "minflair_settings"
    windowTitle: "Minflair Settings"
    contentPadding: 0
    onIsOpenChanged: {
        if (isOpen) {
            if (AppState.pendingSettingsTab !== -1) {
                activeTab = navOrder.includes(AppState.pendingSettingsTab) ? AppState.pendingSettingsTab : navOrder[0];
                AppState.pendingSettingsTab = -1;
            } else {
                activeTab = navOrder[0];
            }
        }
    }

    Connections {
        function onPendingSettingsTabChanged() {
            if (root.isOpen && root.navOrder.includes(AppState.pendingSettingsTab)) {
                root.activeTab = AppState.pendingSettingsTab;
                AppState.pendingSettingsTab = -1;
            }
        }

        target: AppState
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 0

        SettingsSidebar {
            id: sidebar

            Layout.fillHeight: true
            tabs: root.tabMetadata
            order: root.navOrder
            activeTab: root.activeTab
            onTabClicked: (id) => {
                root.activeTab = id;
            }
        }

        ColumnLayout {
            id: contentContainer

            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            AppHeader {
                icon: root.currentTabMeta.icon
                title: root.currentTabMeta.title
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                Item {
                    id: pageContent

                    anchors.fill: parent

                    Loader {
                        anchors.fill: parent
                        sourceComponent: root.pageComponents[root.activeTab]
                    }

                    // Keep the profile decoders alive across tab changes.
                    ProfileSettings {
                        anchors.fill: parent
                        visible: root.activeTab === AppState.profileSettingsTab
                        preloadMedia: root.isOpen
                        mediaEnabled: root.isOpen && visible && !pageEntry.running
                    }

                    Connections {
                        function onActiveTabChanged() {
                            if (root.isOpen && Constants.animFast > 0)
                                pageEntry.restart();

                        }

                        target: root
                    }

                    ParallelAnimation {
                        id: pageEntry

                        NumberAnimation {
                            target: pageContent
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: Constants.animFast
                            easing.type: Easing.OutQuad
                        }

                        NumberAnimation {
                            target: pageOffset
                            property: "y"
                            from: Constants.sizeXs
                            to: 0
                            duration: Constants.animFast
                            easing.type: Easing.OutCubic
                        }

                    }

                    transform: Translate {
                        id: pageOffset
                    }

                }

            }

        }

    }

    Shortcut {
        sequence: "Ctrl+Tab"
        enabled: root.isOpen && root.pageComponents && root.pageComponents.length > 1
        onActivated: {
            let currentIdx = root.navOrder.indexOf(root.activeTab);
            if (currentIdx === -1)
                currentIdx = 0;

            let nextIdx = (currentIdx + 1) % root.navOrder.length;
            root.activeTab = root.navOrder[nextIdx];
        }
    }

    Shortcut {
        sequence: "Ctrl+Shift+Tab"
        enabled: root.isOpen && root.pageComponents && root.pageComponents.length > 1
        onActivated: {
            let currentIdx = root.navOrder.indexOf(root.activeTab);
            if (currentIdx === -1)
                currentIdx = 0;

            let prevIdx = (currentIdx - 1 + root.navOrder.length) % root.navOrder.length;
            root.activeTab = root.navOrder[prevIdx];
        }
    }

    Component {
        id: audioComp

        AudioSettings {
            anchors.fill: parent
        }

    }

    Component {
        id: personalizationComp

        PersonalizationSettings {
            anchors.fill: parent
        }

    }

    Component {
        id: barSettingsComp

        BarSettings {
            anchors.fill: parent
        }

    }

    Component {
        id: effectsComp

        Loader {
            anchors.fill: parent
            sourceComponent: CompositorService.isNiri ? niriEffectsComp : hyprEffectsComp
        }

    }

    Component {
        id: niriEffectsComp

        AppContainer {
            NiriSettings {
                section: "effects"
            }

        }

    }

    Component {
        id: hyprEffectsComp

        EffectsSettings {
            anchors.fill: parent
        }

    }

    Component {
        id: windowComp

        Loader {
            anchors.fill: parent
            sourceComponent: CompositorService.isNiri ? niriWindowsComp : hyprWindowsComp
        }

    }

    Component {
        id: niriWindowsComp

        AppContainer {
            NiriSettings {
                section: "windows"
            }

        }

    }

    Component {
        id: hyprWindowsComp

        WindowSettings {
            anchors.fill: parent
        }

    }

    Component {
        id: integrationsComp

        IntegrationsSettings {
            anchors.fill: parent
        }

    }

    Component {
        id: mouseComp

        MouseSettings {
            anchors.fill: parent
        }

    }

    Component {
        id: inputAndClipboardComp

        InputAndClipboardSettings {
            anchors.fill: parent
        }

    }

    Component {
        id: systemInfoComp

        SystemInfo {
            anchors.fill: parent
        }

    }

    Component {
        id: wallpaperComp

        WallpaperSettings {
            anchors.fill: parent
        }

    }

}
