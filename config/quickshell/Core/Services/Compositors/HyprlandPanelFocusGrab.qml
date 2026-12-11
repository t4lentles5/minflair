import Quickshell.Hyprland

HyprlandFocusGrab {
    required property var panel

    windows: [panel]
    active: panel.focusable
}
