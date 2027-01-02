import importlib.util
import tempfile
import unittest
from pathlib import Path


DOTFILES = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location(
    "infinity_overlay_installer",
    DOTFILES / "install-overlay.py",
)
installer = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(installer)


class InstallerTests(unittest.TestCase):
    def test_full_overlay_installs_files_and_is_idempotent(self):
        with tempfile.TemporaryDirectory() as temporary_directory:
            home = Path(temporary_directory)
            config_dir = home / ".config" / "hypr" / "config"
            config_dir.mkdir(parents=True)
            ags_config = home / ".config" / "ags"
            ags_config.mkdir()
            (ags_config / "app.tsx").write_text("legacy AGS config")
            (config_dir / "bind.lua").write_text(
                """local statusBar = scriptsDir .. "/bar.sh"
-- Status Bar and Panels
-- Screenshot and Screen Record Keybinds
hl.bind("record", hl.dsp.exec_cmd("ags request screenrecord now"))
hl.bind("area", hl.dsp.exec_cmd("ags request screenrecord area"))
"""
            )
            (config_dir / "exec.lua").write_text(
                """    hl.exec_cmd("blueman-applet")
    hl.exec_cmd("clipboard-monitor.sh")
"""
            )

            installer.install_files(home, include_hypr_helpers=True)
            installer.patch_hyprland(home)
            installer.patch_hyprland(home)

            bindings = (config_dir / "bind.lua").read_text()
            startup = (config_dir / "exec.lua").read_text()
            self.assertIn("quickshell --config infinity", bindings)
            self.assertNotIn("ags request screenrecord", bindings)
            self.assertNotIn('exec_cmd("ags', bindings)
            self.assertNotIn('exec_cmd("ags', startup)
            self.assertIn('recordingToggle .. " --area"', bindings)
            self.assertIn("wl-paste --type text --watch cliphist store", startup)
            self.assertIn("wl-paste --type image --watch cliphist store", startup)
            self.assertIn(
                "quickshell --no-duplicate --config infinity",
                startup,
            )
            self.assertTrue(
                (home / ".config" / "quickshell" / "infinity" / "shell.qml").is_file()
            )
            self.assertTrue(
                (
                    home / ".config" / "hypr" / "scripts"
                    / "infinity-screenrecord-toggle.sh"
                ).is_file()
            )
            self.assertFalse(ags_config.exists())


if __name__ == "__main__":
    unittest.main()
