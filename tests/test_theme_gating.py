import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

REPO_ROOT = Path(__file__).resolve().parents[1]
SCRIPTS_DIR = REPO_ROOT / "config" / "quickshell" / "Scripts"
THEME_DIR = SCRIPTS_DIR / "theme"
MANIFEST = REPO_ROOT / "config" / "quickshell" / "components.tsv"

sys.path.insert(0, str(SCRIPTS_DIR))
sys.path.insert(0, str(THEME_DIR))

import apply_cursor
import apply_font
import apply_theme
import minflair_components as components


def recorder(calls, name):
    def record(home, colors):
        calls.append(name)

    return record


class ThemeGatingTests(unittest.TestCase):
    def test_only_enabled_appliers_are_called(self):
        calls = []
        appliers = {
            "kitty": recorder(calls, "kitty"),
            "nvim": recorder(calls, "nvim"),
        }
        with mock.patch.object(apply_theme, "APPLIERS", appliers):
            apply_theme.apply_appliers(
                Path("/tmp"), {}, is_enabled=lambda cid: cid == "kitty"
            )
        self.assertEqual(calls, ["kitty"])

    def test_aeri_sync_respects_selection_and_preserves_player_settings(self):
        with tempfile.TemporaryDirectory() as directory:
            home = Path(directory)
            data = home / "ytm-rs"
            colors = {"accent": "#123456", "opaqueBg": "#111111"}
            with mock.patch.dict(os.environ, {"YTM_DATA_DIR": str(data)}):

                def apply(enabled):
                    apply_theme.apply_appliers(
                        home, colors, is_enabled=lambda cid: enabled and cid == "aeri"
                    )

                apply(True)
                self.assertFalse(data.exists())
                data.mkdir()
                settings = data / "app.ron"
                original = '{\n    "flat_bg": "1",\n    "volume": "42",\n}\n'
                settings.write_text(original)
                theme = data / "theme.conf"
                theme.write_text("bg = #000000\n")
                apply(False)
                self.assertEqual(settings.read_text(), original)
                self.assertEqual(theme.read_text(), "bg = #000000\n")
                apply(True)
                self.assertIn('"volume": "42"', settings.read_text())
                self.assertIn('"custom_accent": "file"', settings.read_text())
                self.assertIn('"flat_bg": "0"', settings.read_text())
                self.assertEqual(
                    theme.read_text(), "background = #111111\naccent = #123456\n"
                )

    def test_all_appliers_disabled(self):
        calls = []
        appliers = {
            "kitty": recorder(calls, "kitty"),
            "nvim": recorder(calls, "nvim"),
        }
        with mock.patch.object(apply_theme, "APPLIERS", appliers):
            apply_theme.apply_appliers(Path("/tmp"), {}, is_enabled=lambda _cid: False)
        self.assertEqual(calls, [])

    def test_appliers_are_mapped_in_the_manifest(self):
        manifest = components.load_manifest(MANIFEST)
        mapped = {
            applier for component in manifest.values() for applier in component.theme
        }
        self.assertTrue(set(apply_theme.APPLIERS).issubset(mapped))


class CursorThemeNameTests(unittest.TestCase):
    """The theme name comes from the saved settings and is written into
    envs.lua, so it has to be escaped or it breaks the file."""

    def test_a_plain_name_is_unchanged(self):
        self.assertEqual(apply_cursor.lua_string("Bibata"), '"Bibata"')

    def test_a_backslash_is_escaped(self):
        self.assertEqual(apply_cursor.lua_string(r"Bibata\Modern"), r'"Bibata\\Modern"')

    def test_a_quote_is_escaped(self):
        self.assertEqual(apply_cursor.lua_string('Bibata"Modern'), r'"Bibata\"Modern"')

    def test_a_newline_is_escaped(self):
        self.assertEqual(apply_cursor.lua_string("a\nb"), r'"a\nb"')

    def test_the_escaped_value_is_never_multiline(self):
        for value in ["a\nb", "a\rb", 'a"b', r"a\b"]:
            self.assertNotIn("\n", apply_cursor.lua_string(value))
            self.assertNotIn("\r", apply_cursor.lua_string(value))

    @mock.patch.dict(os.environ, {"NIRI_SOCKET": ""})
    def test_envs_lua_survives_a_hostile_theme_name(self):
        with tempfile.TemporaryDirectory() as directory:
            home = Path(directory)
            hypr = home / ".config" / "hypr"
            hypr.mkdir(parents=True)
            envs = hypr / "envs.lua"
            envs.write_text(
                'hl.env("XCURSOR_THEME", "Old")\n'
                'hl.env("HYPRCURSOR_THEME", "Old")\n'
                'hl.env("XCURSOR_SIZE", "24")\n'
                'hl.env("HYPRCURSOR_SIZE", "24")\n',
                encoding="utf-8",
            )

            with mock.patch.object(apply_cursor.subprocess, "run"):
                apply_cursor.apply_cursor(
                    r'Bad"Name\With', 32, home=home, is_enabled=lambda _cid: True
                )

            content = envs.read_text(encoding="utf-8")
            # Every line still holds a single, complete Lua call. The quotes
            # are counted ignoring the escaped ones, so an unescaped quote
            # in the theme name is caught.
            for line in content.strip().splitlines():
                self.assertTrue(line.startswith("hl.env("), line)
                self.assertTrue(line.endswith(")"), line)
                unescaped = line.replace('\\"', "").replace("\\\\", "")
                self.assertEqual(unescaped.count('"') % 2, 0, line)
            self.assertIn(r"Bad\"Name\\With", content)


class FontGatingTests(unittest.TestCase):
    def _patch_updates(self):
        return mock.patch.multiple(
            apply_font,
            update_gtk=mock.DEFAULT,
            update_qt=mock.DEFAULT,
            update_hyprland=mock.DEFAULT,
            update_kitty=mock.DEFAULT,
            update_sddm=mock.DEFAULT,
            update_quickshell=mock.DEFAULT,
        )

    def test_font_sync_disabled_only_updates_shell(self):
        home = Path("/tmp/home")
        with self._patch_updates() as mocks:
            apply_font.apply_font(
                "Geist",
                "10",
                home=home,
                is_enabled=lambda cid: cid != "font-sync",
            )
        mocks["update_quickshell"].assert_called_once_with(home, "Geist")
        for name in (
            "update_gtk",
            "update_qt",
            "update_hyprland",
            "update_kitty",
            "update_sddm",
        ):
            mocks[name].assert_not_called()

    def test_disabled_app_is_not_updated(self):
        home = Path("/tmp/home")
        with self._patch_updates() as mocks:
            apply_font.apply_font(
                "Geist",
                "10",
                home=home,
                is_enabled=lambda cid: cid in {"font-sync", "gtk"},
            )
        mocks["update_gtk"].assert_called_once_with(home, "Geist 10")
        mocks["update_kitty"].assert_not_called()
        mocks["update_qt"].assert_not_called()
        mocks["update_quickshell"].assert_called_once_with(home, "Geist")

    @mock.patch.dict(os.environ, {"NIRI_SOCKET": ""})
    def test_all_enabled_updates_every_target(self):
        home = Path("/tmp/home")
        with self._patch_updates() as mocks:
            apply_font.apply_font(
                "Geist", "10", home=home, is_enabled=lambda _cid: True
            )
        mocks["update_gtk"].assert_called_once_with(home, "Geist 10")
        mocks["update_qt"].assert_called_once_with(home, "Geist", "10")
        mocks["update_hyprland"].assert_called_once_with("Geist", "10")
        mocks["update_kitty"].assert_called_once_with(home, "10")
        mocks["update_sddm"].assert_called_once_with(home, "Geist")
        mocks["update_quickshell"].assert_called_once_with(home, "Geist")


class KittyFontGatingTests(unittest.TestCase):
    """The terminal font only reaches Kitty when both components allow it."""

    def _home(self, tmp, kitty_conf=None):
        home = Path(tmp)
        kitty = home / ".config" / "kitty"
        kitty.mkdir(parents=True)
        (kitty / "kitty.conf").write_text(
            kitty_conf if kitty_conf is not None else "font_family JetbrainsMono NF\n",
            encoding="utf-8",
        )
        return home

    def test_font_sync_disabled_does_not_reach_kitty(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = self._home(tmp)
            with mock.patch.object(apply_font, "update_kitty_font") as update:
                apply_font.apply_kitty_font(
                    "New Font", home=home, is_enabled=lambda cid: cid != "font-sync"
                )
            update.assert_not_called()

    def test_kitty_disabled_does_not_reach_kitty(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = self._home(tmp)
            with mock.patch.object(apply_font, "update_kitty_font") as update:
                apply_font.apply_kitty_font(
                    "New Font", home=home, is_enabled=lambda cid: cid != "kitty"
                )
            update.assert_not_called()

    def test_both_enabled_reaches_kitty(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = self._home(tmp)
            with mock.patch.object(apply_font, "update_kitty_font") as update:
                apply_font.apply_kitty_font(
                    "New Font", home=home, is_enabled=lambda _cid: True
                )
            update.assert_called_once_with(home, "New Font")


class KittyFontNameTests(unittest.TestCase):
    """The font family is written into kitty.conf as it is."""

    def _apply(self, tmp, name, initial="font_family JetbrainsMono NF\nfont_size 11\n"):
        home = Path(tmp)
        kitty = home / ".config" / "kitty"
        kitty.mkdir(parents=True)
        (kitty / "kitty.conf").write_text(initial, encoding="utf-8")
        with mock.patch.object(apply_font.subprocess, "run"):
            apply_font.update_kitty_font(home, name)
        return (kitty / "kitty.conf").read_text(encoding="utf-8")

    def test_the_family_is_replaced(self):
        with tempfile.TemporaryDirectory() as tmp:
            content = self._apply(tmp, "JetBrainsMono Nerd Font")
            self.assertIn("font_family JetBrainsMono Nerd Font\n", content)
            self.assertIn("font_size 11\n", content)

    def test_a_backslash_is_written_literally(self):
        with tempfile.TemporaryDirectory() as tmp:
            content = self._apply(tmp, r"Bad\Name")
            self.assertIn(r"font_family Bad\Name", content)

    def test_a_newline_cannot_add_a_setting(self):
        with tempfile.TemporaryDirectory() as tmp:
            content = self._apply(tmp, "Evil\nfont_size 99")
            self.assertIn("font_family Evil font_size 99\n", content)
            # The original setting is still the only font_size in the file.
            self.assertEqual(content.count("font_size"), 2)

    def test_the_family_is_added_when_it_is_missing(self):
        with tempfile.TemporaryDirectory() as tmp:
            content = self._apply(tmp, "Added Font", initial="font_size 11\n")
            self.assertIn("font_family Added Font\n", content)

    def test_a_missing_kitty_conf_is_ignored(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            with mock.patch.object(apply_font.subprocess, "run") as run:
                apply_font.update_kitty_font(home, "New Font")
            run.assert_not_called()


class CursorGatingTests(unittest.TestCase):
    def test_disabled_cursor_does_nothing(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            with mock.patch.object(apply_cursor.subprocess, "run") as run:
                apply_cursor.apply_cursor(
                    "Bibata", "24", home=home, is_enabled=lambda _cid: False
                )
            run.assert_not_called()
            self.assertFalse((home / ".icons").exists())

    def test_enabled_cursor_updates_settings(self):
        for niri_socket, hyprland_enabled, expect_hyprctl in (
            ("", True, True),
            ("", False, False),
            ("/run/niri.sock", True, False),
        ):
            with self.subTest(
                niri_socket=niri_socket, hyprland_enabled=hyprland_enabled
            ):
                with tempfile.TemporaryDirectory() as tmp:
                    home = Path(tmp)
                    with (
                        mock.patch.dict(
                            apply_cursor.os.environ, {"NIRI_SOCKET": niri_socket}
                        ),
                        mock.patch.object(apply_cursor.subprocess, "run") as run,
                    ):
                        apply_cursor.apply_cursor(
                            "Bibata",
                            "24",
                            home=home,
                            is_enabled=lambda cid: cid == "cursor"
                            or (cid == "hyprland" and hyprland_enabled),
                        )
                    self.assertTrue(
                        (home / ".icons" / "default" / "index.theme").is_file()
                    )
                    commands = [call.args[0][0] for call in run.call_args_list]
                    self.assertEqual(
                        commands,
                        ["gsettings", "gsettings"]
                        + (["hyprctl"] if expect_hyprctl else []),
                    )


class SddmCacheGatingTests(unittest.TestCase):
    def test_sddm_cache_writes_are_gated_in_qml(self):
        for relative in (
            "config/quickshell/Core/Services/WallpaperManager.qml",
            "config/quickshell/Core/Services/SettingsService.qml",
        ):
            text = (REPO_ROOT / relative).read_text(encoding="utf-8")
            self.assertIn(
                'grep -qxF sddm \\"$HOME/.config/minflair/preferences.conf\\"',
                text,
                f"{relative} does not check the sddm preference",
            )


if __name__ == "__main__":
    unittest.main()
