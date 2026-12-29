<div align="center">

# Minflair

**Minimal by design. Beautiful in every detail.**

Minflair is a modular Arch Linux desktop for Hyprland and Niri, powered by Quickshell.
Soft curves, subtle transitions and colors drawn from your wallpaper tie the desktop together.

[Install](#quick-install) · [Video Tutorial](https://www.youtube.com/watch?v=Xb6YefnrQtU) · [Gallery](#gallery) · [Wallpapers](https://github.com/t4lentles5/minflair-assets#wallpapers) · [Documentation](#documentation) · [Discussions](https://github.com/t4lentles5/minflair/discussions)

<img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/preview.webp" alt="Minflair desktop preview" />

</div>

## Make it yours

- **Hyprland and Niri** — Choose either compositor or install both. Minflair adapts the bar, workspaces, settings, shortcuts, and capture tools to the active session.
- **Welcome tour and update highlights** — Find the default shortcuts for your compositor after installation and see up to three release highlights after an update. See the [desktop notices](docs/INSTALL.md#desktop-notices).
- **Unique shell styles** — Switch live between **Convex**, **Island** and the new **Edge** top bar in Settings → Desktop Bar. [See what’s new in 2.6.0](CHANGELOG.md#260---2026-12-25).
- **Adaptive wallpaper theming** — Your bar, terminals, Neovim, GTK, Qt, SDDM, Obsidian and supported apps follow the active wallpaper in real time. On colorful wallpapers you can pick which of the dominant colors drives the accent.
- **Unified OSD and hardware controls** — Volume, microphone, brightness, keyboard locks, touchpad toggles and power alerts, integrated into the active bar style.
- **Settings center and wallpaper tools** — Preview images and MP4 or WebM videos with `Ctrl+Alt+W`. Quickshell renders wallpapers directly. Crop a photo, GIF or video for your avatar and banner in Settings → Profile.
- **Aeri (YouTube Music)** — The optional `aeri` component installs `ytm-rs-bin` from the AUR and syncs the player’s accent and background. Pass `--exclude aeri` to skip both during installation or update.
- **Music, notifications and calendar** — Media controls with a live visualizer, grouped notifications and a calendar shared by all three bar styles.
- **Smart launcher and clipboard** — App search with an inline calculator, web search prefixes, quick commands and clipboard history.
- **Pomodoro and system monitor** — Focus cycles with notifications, plus live CPU, GPU, RAM and storage metrics.
- **Gaming mode** — A lightweight bar and gaming power profile, with compositor tuning for VRR and visual effects on Hyprland and Niri.
- **Package manager and lock screen** — A graphical Arch/AUR package store and a wallpaper-matched lock screen with PAM authentication.
- **Developer-ready terminal** — Zsh, Starship, fast directory jumping, LazyGit, kitty layouts and a theme-synced Neovim setup.
- **Battery health protection** — Optional 80% charge limit for supported laptops.

## Quick Install

Run this from a terminal as your normal user on Arch Linux or an Arch-based distribution.

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/t4lentles5/minflair/main/bootstrap.sh)"
```

The bootstrap installs build prerequisites, clones Minflair to `~/.minflair` and builds the CLI in `~/.local/bin`. The interactive selector starts with both compositors selected. Keep either one or both, and choose which optional configurations to install. Reboot after installation and select an installed session at login.

The welcome tour shows default shortcuts for your compositor. After updates, Minflair can show up to three release highlights. [Install guide](docs/INSTALL.md) · [Desktop notices](docs/INSTALL.md#desktop-notices-and-previews)

<details>
<summary>Bootstrap flags, paths and version pinning</summary>

The bootstrap script installs the build tools, clones Minflair into
`~/.minflair`, builds the `minflair` CLI into `~/.local/bin`, saves the
repository path in `~/.config/minflair/repo` and starts `minflair install`.
Minflair's zsh configuration adds `~/.local/bin` to `PATH`. If you did not
select the zsh component, or you use another shell, add it yourself and reload
the shell. For bash:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
exec bash
```

Run the bootstrap with `bash -c "$(curl ...)"` so the component selector can read terminal input. To pass installer flags, use this form.

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/t4lentles5/minflair/main/bootstrap.sh)" -- --exclude kitty,nvim
```

Download the script to review it before running. The following pin uses the existing `v2.4.0` tag as an example.

```bash
curl -fsSL https://raw.githubusercontent.com/t4lentles5/minflair/main/bootstrap.sh \
  -o /tmp/minflair-bootstrap.sh
MINFLAIR_REF=v2.4.0 bash /tmp/minflair-bootstrap.sh
```

`MINFLAIR_DIR`, `MINFLAIR_BIN_DIR`, `MINFLAIR_REPO_URL` and `MINFLAIR_REF`
override the clone directory, the CLI destination, the remote and the branch or
tag. See [docs/ADVANCED.md](docs/ADVANCED.md#bootstrap-environment-variables).

#### Select Niri only

The following command selects Niri only.

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/t4lentles5/minflair/main/bootstrap.sh)" -- --include niri --exclude hyprland
```

For an existing git-based installation, use
`minflair update --pull --include niri` to update and explicitly enable Niri.
Keep Hyprland selected if you want both sessions. See the
[Niri setup and shortcut guide](docs/SETUP.md#niri-keyboard-shortcuts).

</details>

<details>
<summary>Manual Git installation and prerequisites</summary>

- **Arch Linux** or an Arch-based distribution.
- A normal user account. Minflair refuses to run as root.
- `git`, `base-devel` and `pacman`.
- **Rust and Cargo** to build the `minflair` CLI.
- Python 3, `yay`/`paru` and the desktop dependencies are installed by the
  installer itself.

Install the build prerequisites first:

```bash
sudo pacman -S --needed git base-devel rust
```

> [!NOTE]
> The `rust` package provides `rustc` and `cargo`. If you already use `rustup`,
> `rust-toolchain.toml` pins a stable toolchain and the required components.

```bash
# Shallow clone to save space and time
git clone --depth 1 https://github.com/t4lentles5/minflair.git ~/.minflair
cd ~/.minflair

# Install the minflair CLI (the first build downloads the Rust dependencies)
cargo install --path cli --locked

# Run the installer
minflair install
```

`cargo install` puts the binary in `~/.cargo/bin`, which rustup adds to your
`PATH`. If you installed Rust from the `rust` package, make sure that directory
is in your shell configuration:

```bash
export PATH="$HOME/.cargo/bin:$PATH"   # add it to ~/.zshrc
```

As an alternative, build explicitly and copy the binary to a directory that is
already in `PATH`:

```bash
cargo build --release --locked
sudo install -Dm755 target/release/minflair /usr/local/bin/minflair
```

`minflair` finds the repository automatically from the path saved by
`bootstrap.sh`, and when it is in `~/.minflair` (or `~/.dotfiles`). For a clone
in another location, pass `--repo <path>` or set `MINFLAIR_REPO`.

`minflair install` and `minflair update` run the native Rust pipelines for the selector, preferences, backups, themes, services and reloads. The compatibility scripts `./install.sh` and `./update.sh` also work without the CLI and accept the same preferences and flags.

Choose `yay` or `paru` in the selector for use by the installer, updater and Package Manager. To change components later, use `minflair components edit` or `minflair components enable` / `disable`. Add `--apply` to save and update in one step. [Component guide](docs/COMPONENTS.md#changing-components-with-the-cli)

</details>

<details>
<summary>Build an Arch package locally</summary>

The packages in [`packaging/aur`](packaging/aur) install the CLI and the
configuration source under `/usr/share/minflair`. They are **not published on
the AUR yet**. Publication is pending because the maintainer does not have
an AUR account and new account registration is restricted. The following
commands build `minflair-git` locally from `main`.

```bash
git clone https://github.com/t4lentles5/minflair.git
cd minflair/packaging/aur/minflair-git
makepkg -si
```

Then deploy the desktop configuration as your normal user:

```bash
minflair install
```

For local package updates, run `git pull --ff-only` in the clone, run
`makepkg -si` again, then apply the configuration with `minflair update`.
Pacman manages the source for packaged installs, so use `minflair update`
without `--pull`. If you previously used `bootstrap.sh`, remove the saved
repository marker so the packaged copy is used:

```bash
rm -f ~/.config/minflair/repo
```

See [docs/AUR.md](docs/AUR.md) for migration, uninstall and troubleshooting.

</details>

## Updating

With `minflair` in `PATH`, pull and update in one step:

```bash
minflair update --pull
```

<details>
<summary>Update details and manual commands</summary>

`--pull` runs `git pull --ff-only` and then rebuilds and reinstalls the CLI
automatically, so the command stays up to date. Use `--no-build` to skip the
rebuild. Omitting `--pull` (the default, also available as `--no-pull`) applies
the source already in the repository.

> [!NOTE]
> For a local `makepkg` build, pull the packaging repository, rebuild the
> package, and run `minflair update` without `--pull`.
> See [docs/AUR.md](docs/AUR.md).

To update manually instead:

```bash
cd ~/.minflair
git pull --ff-only
cargo install --path cli --locked --force
minflair update
```

> If you cloned Minflair before 2.2.0, the repository may still be in
> `~/.dotfiles`. The folder name does not affect the CLI, `install.sh` or
> `update.sh`.

The updater backs up replaced files to `~/.minflair_backup/<timestamp>/`,
copies the updated configuration, installs new dependencies, refreshes the
`minflair-sddm` theme, and reloads Quickshell and the active Hyprland session
where applicable. Niri reloads its configuration automatically.

> [!NOTE]
> The update overwrites configuration files with the repository versions.
> Previous files are kept in the backup directory. See
> [docs/INSTALL.md](docs/INSTALL.md#restoring-a-backup) for restore commands and
> the SDDM preview command.

</details>

<details>
<summary>Diagnostics</summary>

The CLI can inspect the environment before or after installing:

```bash
minflair doctor             # human-readable report
minflair doctor --packages  # also check packages.txt and packages-aur.txt
minflair doctor --json      # machine-readable report for automation
```

`doctor` checks the Arch base, required tools, repository, manifest,
preferences, AUR helper, themes, services, and the active Niri or Hyprland
session with Quickshell. It never changes anything.

</details>

## Gallery

Switch between Convex and Island from the Settings app.

### Convex

Control Center, Notifications, Music and Dashboard open along the top curve. Launcher, Clipboard and Wallpaper Selector open along the bottom.

<img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/convex.png" alt="Convex Style Preview" />

### Island

Notifications, media playback and quick controls expand from the center of the floating bar.

<img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/island.webp" alt="Island Style Preview" />

### Edge Style

A minimalist bar with soft curves, centered along the top of the screen.

<img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/edge.png" alt="Edge Style Preview" />

### 🎮 Gaming Mode

A compact bar for gaming sessions with a gaming power profile. On Hyprland
and Niri, the profile disables compositor effects and enables VRR on supported
displays.

<img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/gaming.webp" alt="Gaming Mode Preview" />

### Desktop Applications

<table align="center">
  <tr>
    <td align="center" width="50%">
      <b>Settings App</b><br />
      <img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/settings.png" alt="Settings App" /><br />
      Complete control over wallpapers, cropping, touchpad, and desktop effects.
    </td>
    <td align="center" width="50%">
      <b>Package Manager</b><br />
      <img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/package-manager.png" alt="Package Manager" /><br />
      Searchable GUI store to inspect, install, and update Arch &amp; AUR packages.
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <b>Keybinds Cheat Sheet</b><br />
      <img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/keybinds.png" alt="Keybinds Cheat Sheet" /><br />
      Interactive shortcut browser for Hyprland and Niri.
    </td>
    <td align="center" width="50%">
      <b>Pomodoro</b><br />
      <img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/pomodoro.png" alt="Pomodoro Timer Preview" /><br />
      Focus timer with configurable cycles, notifications, sound cues, and daily session tracking.
    </td>
  </tr>
</table>

### Lock Screen

The wallpaper-matched lock screen features PAM authentication, unlock
transitions, and real-time battery and system status. On Niri, swayidle manages
idle locking. Minflair uses swaylock as a fallback when Quickshell cannot
secure the session.

<img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/lockscreen.png" alt="Lock Screen Preview" />

### SDDM Login Screen

The `minflair-sddm` login theme uses your active wallpaper and supports a profile picture.

<img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/sddm.png" alt="SDDM Login Screen Preview" />

### On-Screen Display

Centralized, minimal on-screen displays integrated natively into Quickshell IPC across Convex, Island and Edge. Delivers instant visual feedback for volume, microphone mute, display brightness, Caps/Num Lock keys, touchpad toggles, power notifications, and screen capture actions.

<img src="https://raw.githubusercontent.com/t4lentles5/minflair-assets/main/previews/osd.webp" alt="OSD Preview" />

### Shell Utilities

- **Notification Center**: Dedicated panel for alert history with per-app grouping, expandable stacks, and an unread badge on the bar.
- **Music & Visualizer**: Sleek media player with album artwork, live audio bars, and seek control.
- **Smart Launcher & Clipboard**: Keyboard-driven app search with calculator, web search prefixes, quick commands, and clipboard history management.
- **Calendar**: Unified calendar popup shared across Convex, Island and Edge.
- **System Usage**: CPU, GPU, memory, and storage monitoring with live metrics and per-disk details.
- **Screen Capture**: All-in-one screenshot tool (region/window/delay/OCR) and screen recorder.

## Keybinds

> [!NOTE]
> Open the **Keybinds Cheat Sheet** with `Super+K` on Hyprland or
> `Mod+Alt+K` on Niri. The table below lists Hyprland shortcuts. See the
> [Niri shortcut table](docs/SETUP.md#niri-keyboard-shortcuts) for Niri.

| Shortcut         | Action              |
| :--------------- | :------------------ |
| `CTRL + ALT + D` | Dashboard           |
| `CTRL + ALT + M` | Music player        |
| `CTRL + ALT + N` | Notification Center |
| `CTRL + ALT + F` | System Usage        |
| `CTRL + ALT + C` | Calendar            |
| `CTRL + ALT + T` | Pomodoro            |
| `CTRL + ALT + W` | Wallpaper Selector  |
| `SUPER + V`      | Clipboard history   |
| `SUPER + S`      | Minflair Settings   |

## Documentation

| Guide                                      | Contents                                           |
| ------------------------------------------ | -------------------------------------------------- |
| [Install and update](docs/INSTALL.md)      | Selector, preferences and partial adoption         |
| [Packaged installs](docs/AUR.md)           | Build with makepkg, update and migrate             |
| [Advanced usage](docs/ADVANCED.md)         | Non-interactive flags, dry runs and automation     |
| [Components](docs/COMPONENTS.md)           | Manifest format and runtime gating                 |
| [Post-installation setup](docs/SETUP.md)   | Avatar, wallpapers, monitors, OCR and DDC/CI       |
| [Troubleshooting](docs/TROUBLESHOOTING.md) | Logs, brightness, notifications and install errors |

[Changelog](CHANGELOG.md) · [Releases](https://github.com/t4lentles5/minflair/releases)

## Community

- **Questions and installation help** — [Discussions → Q&A](https://github.com/t4lentles5/minflair/discussions/categories/q-a)
- **Screenshots and customizations** — [Discussions → Show and tell](https://github.com/t4lentles5/minflair/discussions/categories/show-and-tell)
- **Release notes and launch posts** — [Discussions → Announcements](https://github.com/t4lentles5/minflair/discussions/categories/announcements)
- **Bugs and feature requests** — [Issues](https://github.com/t4lentles5/minflair/issues)

## License and Credits

This project is licensed under the [GNU General Public License v3.0](LICENSE).

### Third-Party Assets & Projects

- **Tabler Icons**: Licensed under the [MIT License](https://github.com/tabler/tabler-icons/blob/master/LICENSE).
- **Material Symbols (Google Fonts)**: Licensed under the [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0).
- **Material GNOME Theme**: Custom fork at [t4lentles5/material-gnome-theme](https://github.com/t4lentles5/material-gnome-theme) (upstream: [SakibShahariar/material-gnome-theme](https://github.com/SakibShahariar/material-gnome-theme)), licensed under the [GNU General Public License v3.0](https://github.com/SakibShahariar/material-gnome-theme/blob/main/LICENSE).
- **tokyo-night-sddm**: Custom fork at [t4lentles5/tokyo-night-sddm](https://github.com/t4lentles5/tokyo-night-sddm) (`minflair-sddm`) (upstream: [rototrash/tokyo-night-sddm](https://github.com/rototrash/tokyo-night-sddm)), licensed under the [GNU General Public License v3.0](https://github.com/rototrash/tokyo-night-sddm/blob/master/LICENSE). Tailored for Minflair with dynamic wallpaper background synchronization.
- **luna.nvim**: Custom fork at [t4lentles5/luna.nvim](https://github.com/t4lentles5/luna.nvim) (upstream: [WTFox/luna.nvim](https://github.com/WTFox/luna.nvim)), licensed under the [MIT License](https://github.com/WTFox/luna.nvim/blob/main/LICENSE). Tailored specifically for Minflair to enable real-time dynamic palette hot-reloading and automatic Lualine synchronization.
- **Simple Icons**: Licensed under the [CC0 1.0 Universal License](https://creativecommons.org/publicdomain/zero/1.0/).
