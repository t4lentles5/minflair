# Post-installation setup

After `./install.sh` finishes, complete these steps.

## 1. Reboot

Reboot so all services, themes and shell environments take effect:

```bash
sudo reboot
```

## 2. Customize your profile and desktop bar

Open **Settings → Profile** to edit your local display name and bio. Choose
**Custom** for the profile photo or banner to pick a PNG, JPEG, WebP, GIF,
MP4 or WebM file. Adjust the crop in the preview. For animated avatars,
Minflair saves a static PNG of the first frame for SDDM.

To use an existing `~/.face` image, select **System** under **Profile photo**.
**Auto** prefers your GitHub avatar when available.

In **Settings → Desktop Bar → Bar Style**, switch between Convex, Island
and Edge. Under **Workspaces**, choose Kanji, Numbers or Dots. If you used
`--no-packages`, install `fontconfig` and `noto-fonts-cjk` for Kanji labels,
then restart Quickshell so it detects the font.

## 3. Add your wallpapers

Wallpapers are stored in `~/Pictures/Wallpapers/`. Add images or MP4 and WebM videos,
then open the selector with `Ctrl + Alt + W`. Quickshell handles playback
directly. If you used `--no-packages`, install `qt6-multimedia-ffmpeg` for
video playback and `ffmpeg` for frame extraction. After upgrading from
2.5.0, log out and back in to end any old `awww-daemon` session.

### Sync Aeri with your wallpaper

The `aeri` component installs `ytm-rs-bin` through your AUR helper. Launch
Aeri once so it creates `app.ron`, then apply a wallpaper. Minflair sets
the accent source to `file`, disables the flat background override and writes
the colors to `theme.conf` in Aeri’s data directory (normally
`~/.local/share/ytm-rs/`). To stop future syncs and package requests, run
`minflair components disable aeri`. This leaves the player and its current
settings in place.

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
custom config path. Open Niri's own shortcut overlay on demand with
`Mod+Shift+/`. Minflair skips that overlay at login. In a regular Niri
session, `Mod` is usually Super.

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
| Send to scratchpad / show or hide scratchpad          | `Mod+N` / `Mod+Shift+N`                                                |
| Restore a window from the scratchpad                  | `Mod+Ctrl+N` while viewing the scratchpad                              |
| Pin or unpin a window                                 | `Mod+Alt+P`                                                            |

Workspace numbers are positions on the current monitor. `0` refers to
position 10. If that position does not exist, Niri uses the last workspace.
Configure multiple keyboard layouts to use `Mod+Space`.

Niri uses columns and tabs for grouping. Use `Mod+[` or `Mod+]` to move a
window between its own column and an adjacent column. Pseudotiling and group
locking are specific to Hyprland. In Niri, use the width and height shortcuts
to size individual tiled windows.

The scratchpad is a regular named workspace created on demand. The restore
shortcut brings the focused scratchpad window back to your previous workspace.
Pinned windows float and follow workspace switches on the same monitor.
Restarting Quickshell clears the pin state.

### Niri settings in Quickshell

- **Windows & Display** saves resolution, refresh rate, scale, and position for
  active displays. Settings copies the other fields from a matching custom
  output rule when it saves the override. It also controls inner gaps, outer
  gaps, corner radius, and borders.
- **Visual Effects** controls window and shell animations, opacity, shadows,
  and blur on Niri 26.04. Niri covers the Convex bar in true fullscreen.
- **Mouse & Touchpad** controls sensitivity, acceleration, button handedness,
  scrolling, cursor appearance, and touchpad behavior. Focus and pointer-warp
  options already set in your KDL remain controlled by that file.
- **Keyboard & Clipboard** includes a layout picker, direct XKB code entry,
  and repeat settings. A custom XKB keymap file controls the available layouts.

Minflair validates changes before saving them in included files beside your
Niri configuration. `minflair-displays.kdl` holds monitor overrides and
`minflair-settings.kdl` holds other preferences. Place window rules that should
take precedence after the settings include.

### Niri session and hardware keys

`swayidle` locks the session after 10 minutes of inactivity, powers off
monitors after 15, and requests suspension after 20 once the lock is
secure. Monitors wake when activity resumes or the system wakes. Quickshell
provides the themed lock screen, with swaylock as the fallback.

Volume, microphone, brightness, and media keys show Minflair feedback
when Quickshell is running. Caps Lock and Num Lock show feedback when the
kernel exposes readable keyboard LEDs. `Mod+Ctrl+T` toggles the touchpad. The
off state is saved in `minflair-settings.kdl`; turning it back on
restores your own touchpad settings.

The Niri component installs `xwayland-satellite` for X11 apps. Gaming Mode
enables VRR on connected displays that support it and disables compositor
effects. Power Saver turns off compositor animations, blur, and shadows.

### Capture and recording in Niri

Open the capture menu with `Mod+Shift+S`. Full Screen captures all connected
displays, and the area options open a selection overlay. The delayed options
wait three seconds. Niri's native `Ctrl+Print` captures the focused display.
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
