# Post-installation setup

After `./install.sh` finishes, complete these steps.

## 1. Reboot

Reboot so all services, themes and shell environments take effect:

```bash
sudo reboot
```

## 2. Set your profile picture (`.face`)

To display your personal avatar on the dashboard, lock screen and SDDM login
screen, place a square image (`PNG` or `JPG`) at `~/.face`:

```bash
cp /path/to/your/avatar.png ~/.face
```

SDDM runs under its own system user (`sddm`). Because user home directories
default to `700` (`drwx------`) permissions on Linux, grant SDDM traversal and
read access via ACL so the avatar appears on the login screen:

```bash
setfacl -m u:sddm:x "$HOME"
setfacl -m u:sddm:r "$HOME/.face"
```

## 3. Add your wallpapers

Wallpapers are stored in `~/Pictures/Wallpapers/`. Add your favorite images
there and use the wallpaper selector (`Ctrl + Alt + W`) to switch between them
instantly.

## 4. Monitor configuration

Displays are configured to auto-detect by default. If you need a custom
resolution, refresh rate or multi-monitor arrangement, configure:

```bash
~/.config/hypr/monitors.lua
```

## 5. Restore from backup

The installer preserves a timestamped backup of your previous configuration at:

```text
~/.minflair_backup/<timestamp>/
```

Backups created by older versions remain in `~/.dotfiles_backup/<timestamp>/`.

## 6. OCR text extraction languages

The screen capture OCR feature comes with English and Spanish language packs
preinstalled. To add other languages (such as French, German or Japanese),
install the corresponding package:

```bash
# Example for French
sudo pacman -S tesseract-data-fra
```

## Niri keyboard shortcuts

Press `Mod+Alt+K` to open the Minflair Keybinds Cheat Sheet. It lists
shortcuts from your Niri configuration, including files loaded with
`include`. Set `NIRI_CONFIG` before starting the session if you use a
custom config path. Open Niri's own shortcut overlay with
`Mod+Shift+/`. In a regular Niri session, `Mod` is usually Super.

| Action                                                | Shortcut                                                               |
| ----------------------------------------------------- | ---------------------------------------------------------------------- |
| Terminal / floating terminal                          | `Mod+T` / `Mod+Shift+Enter`                                            |
| File manager / browser                                | `Mod+E` / `Mod+B`                                                      |
| Launcher / clipboard history                          | `Mod+D` / `Ctrl+Alt+V`                                                 |
| Control Center / Notification Center                  | `Ctrl+Alt+S` / `Ctrl+Alt+N`                                            |
| Dashboard / system usage                              | `Ctrl+Alt+D` / `Ctrl+Alt+F`                                            |
| Music / calendar / Pomodoro                           | `Ctrl+Alt+M` / `Ctrl+Alt+C` / `Ctrl+Alt+T`                             |
| Wallpaper picker / color picker                       | `Ctrl+Alt+W` / `Mod+Shift+C`                                           |
| Capture menu / power menu                             | `Mod+Shift+S` / `Ctrl+Alt+X`                                           |
| Minflair settings / package manager                   | `Mod+S` / `Ctrl+Alt+P`                                                 |
| Lock session / exit Niri                              | `Super+Alt+L` / `Mod+Shift+E`                                          |
| Restart Quickshell / switch keyboard layout           | `Mod+Alt+R` / `Mod+Space`                                              |
| Focus / move within the layout                        | `Mod+arrow` / `Mod+Ctrl+arrow`                                         |
| Toggle floating / center window / center column       | `Mod+V` / `Mod+Alt+C` / `Mod+C`                                        |
| Maximize column / maximize window / fullscreen        | `Mod+F` / `Mod+M` / `Mod+Shift+F`                                      |
| Resize width / resize height                          | `Mod+-` or `Mod+=` / `Mod+Shift+-` or `Mod+Shift+=`                    |
| Swap windows between columns                          | `Mod+Alt+Shift+Left` or `Mod+Alt+Shift+Right`                          |
| Focus workspace / send a single window                | `Mod+1…0` / `Mod+Shift+1…0`                                            |
| Send an entire column                                 | `Mod+Ctrl+1…0`                                                         |
| Previous / next workspace                             | `Mod+PageUp` / `Mod+PageDown` (also `Mod+I` / `Mod+U`, or `Mod+wheel`) |
| Toggle column tabs / add or remove window from column | `Mod+W` / `Mod+[` or `Mod+]`                                           |
| Return to the last visited workspace                  | `Mod+Alt+Tab`                                                          |
| Cycle through windows in a column                     | `Mod+Alt+G`                                                            |

Workspace numbers are positions on the current monitor. `0` refers to
position 10. If that position does not exist, Niri uses the last workspace.
Configure multiple keyboard layouts to use `Mod+Space`.

Niri uses columns and tabs for grouping. Hyprland's split toggle,
pseudotiling, pinning, group locking and minimize scratchpad have no
direct equivalent in this configuration.

### Niri settings in Quickshell

- **Windows & Display** reads connected displays from Niri. It can save
  resolution, refresh rate, scale, and position for displays without a
  custom `output` rule. It also controls gaps, corner radius, and borders.
- **Visual Effects** controls animations, opacity, and shadows. Blur stays
  compositor-specific. Niri 26.04 reports windowed fullscreen through the
  same Wayland flag as fullscreen, so the Convex bar treats both as fullscreen.
- **Keyboard & Clipboard** supports XKB layout codes such as `us,latam`,
  repeat delay, and repeat rate. A custom XKB keymap file still takes precedence.

On the first save, Minflair adds an include for `minflair-settings.kdl`
beside the active Niri configuration. It validates changes before saving.
Place any window rules that should take precedence after that include.

### Niri session and hardware keys

`swayidle` locks the session after 10 minutes of inactivity, powers off
monitors after 15, and requests suspension after 20 once the lock is
secure. Monitors wake when activity resumes or the system wakes.

Volume, microphone, brightness, and media keys show Minflair feedback
when Quickshell is running. `Mod+Ctrl+T` toggles the touchpad. The
off state is saved in `minflair-settings.kdl`; turning it back on
restores your own touchpad settings.

### Capture and recording in Niri

Open the capture menu with `Mod+Shift+S`. The delayed options wait three
seconds before taking the screenshot or opening Niri's area selector.
Extract Text copies OCR output in English and Spanish to the clipboard.

**Record Full** opens the system capture portal when GPU Screen Recorder
and the GNOME portal are installed. On existing installations without
these packages, it records the focused monitor with `wf-recorder`.
**Record Area** lets you draw a region within a monitor
using `slurp`. Stop either recording from the capture menu or the recording
indicator in the bar. Recordings with desktop audio are saved as MKV in
`$XDG_VIDEOS_DIR/Recordings` or `~/Videos/Recordings`.

## 7. Battery charge limit (laptops)

The Control Center includes an 80% charge limit toggle to prolong battery
lifespan. The installer automatically detects your hardware and configures
support for major laptop brands (ASUS, Lenovo, Dell, Acer, Apple Silicon,
Framework, HP and others).

## 8. Brightness on external monitors (DDC/CI)

Internal laptop panels are controlled with `brightnessctl` out of the box.
External monitors are controlled over DDC/CI with `ddcutil`, which the
installer installs and configures: the `i2c-dev` module is loaded on boot and
your user is added to the `i2c` group.

The group change only takes effect after logging out and back in (the installer
already asks you to reboot). To check which backend is active at any time:

```bash
~/.config/quickshell/Scripts/system/brightness.sh backend
```

It prints `brightnessctl` for an internal panel, `ddcutil` for external
monitors, or `none` when no supported display is found. On a laptop, the
internal panel always takes priority over connected external monitors.
