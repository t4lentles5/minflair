import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Core.Components

AppHeader {
    id: headerRoot

    required property var keybindsRoot

    title: keybindsRoot.selectedCategory === "All" ? "All Keybinds" : keybindsRoot.selectedCategory
    icon: keybindsRoot.selectedCategory === "All" ? "keyboard" : keybindsRoot.categoryIcon(keybindsRoot.selectedCategory)
    statusText: keybindsRoot.searchText !== "" ? (keybindsRoot.displayedBinds.length + " shortcuts found") : (keybindsRoot.selectedCategory === "All" ? (keybindsRoot.totalKeybinds + " shortcuts") : (keybindsRoot.categoryBindCount(keybindsRoot.selectedCategory) + " shortcuts"))
}
