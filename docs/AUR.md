# Installing Minflair from a package

> [!IMPORTANT]
> Publication on the AUR is pending because the maintainer does not have an
> AUR account and new account registration is restricted. Build from
> [`packaging/aur`](../packaging/aur) with `makepkg`.

The packages install the `minflair` CLI and the configuration source under
`/usr/share/minflair`. The installer then copies the selected components into
your home directory, exactly like the bootstrap and git workflows.

| Package | Build | Best for |
| --- | --- | --- |
| `minflair` | Compiles the CLI from the release source | Normal installs |
| `minflair-bin` | Downloads the prebuilt static binary | Machines without a Rust toolchain |
| `minflair-git` | Tracks `main` | Testing unreleased changes |

All three provide `minflair` and conflict with each other.

## Install without the AUR

The following commands build `minflair-git` from `main`.

```bash
git clone https://github.com/t4lentles5/minflair.git
cd minflair/packaging/aur/minflair-git
makepkg -si
```

`makepkg -si` needs `base-devel`. `minflair` and `minflair-git` also need
the `rust` package to build the CLI. The stable recipes (`minflair` and
`minflair-bin`) use the release recorded in their `PKGBUILD` files. Their
2.5.0 update depends on the assets and `SHA256SUMS` from GitHub Releases.

Then deploy the desktop configuration as your normal user:

```bash
minflair install
```

The component selector works the same as in the bootstrap installer. Reboot
after the first installation so services, themes and shell changes take effect.

## Update

These commands update the local clone, rebuild the package, and apply the
configuration.

```bash
cd minflair
git pull --ff-only
cd packaging/aur/minflair-git
makepkg -si
minflair update
```

Do **not** pass `--pull`. That flag runs `git pull` and rebuilds the CLI, which
does not apply to a package-managed copy. `minflair update` without `--pull`
uses the source already installed in `/usr/share/minflair`.

## Migrating from bootstrap or a git clone

`minflair` looks for the repository in several places. A path saved by
`bootstrap.sh` in `~/.config/minflair/repo` takes priority over
`/usr/share/minflair`, so remove the marker when switching to a package:

```bash
rm -f ~/.config/minflair/repo
```

You can keep the old clone for reference, but the package copy is the one that
will be updated by pacman. If you want to be explicit, pass the packaged path:

```bash
minflair doctor --repo /usr/share/minflair
minflair install --repo /usr/share/minflair
```

## Uninstall

```bash
sudo pacman -Rns minflair
```

Use the name you installed (`minflair`, `minflair-bin` or `minflair-git`). This
removes the CLI and `/usr/share/minflair`. Your deployed configuration in
`~/.config`, your backups in `~/.minflair_backup` and the SDDM theme are left
untouched.

## Troubleshooting

- `minflair: command not found`: make sure `/usr/bin` is in `PATH`.
- `makepkg: command not found`: install `base-devel`.
- `==> ERROR: Missing dependencies` (`-> rust`) while building `minflair` or
  `minflair-git`: install the `rust` package, or use `minflair-bin`, which needs
  no toolchain.
- `could not locate the Minflair repository`: remove a stale
  `~/.config/minflair/repo` marker or pass `--repo /usr/share/minflair`.
- `not a git checkout`: the package manages the source. Rebuild the local
  package and run `minflair update` without `--pull`.
- `minflair doctor` reports a version mismatch: update the package and run
  `minflair update` so the configuration matches the binary.
