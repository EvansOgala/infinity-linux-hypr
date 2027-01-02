#!/usr/bin/env python3

import argparse
import shutil
from pathlib import Path


SOURCE = Path(__file__).resolve().parent
CONFIG_SOURCE = SOURCE / ".config" / "quickshell" / "infinity"
RECORDING_SOURCE = (
    SOURCE / ".config" / "hypr" / "scripts" / "infinity-screenrecord-toggle.sh"
)


def replace_status_bindings(bindings: str) -> str:
    start_marker = "-- Status Bar and Panels"
    end_marker = "-- Screenshot and Screen Record Keybinds"
    if (
        start_marker not in bindings
        and "-- Infinity Quickshell UI" in bindings
    ):
        return bindings
    if bindings.count(start_marker) != 1 or bindings.count(end_marker) != 1:
        raise RuntimeError("Could not find the expected ArchEclipse keybind section.")

    start = bindings.index(start_marker)
    end = bindings.index(end_marker)
    if end <= start:
        raise RuntimeError("ArchEclipse keybind section markers are out of order.")

    replacement = """-- Infinity Quickshell UI
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleBar"))
hl.bind(mainMod .. " + ALT_L", hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleBar"))
hl.bind(mainMod .. " + SUPER_L",
    hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleLauncher"),
    { release = true })
hl.bind(mainMod .. " + m", hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleControls"))
hl.bind(mainMod .. " + r", hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleControls"))
hl.bind(mainMod .. " + l", hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleControls"))
hl.bind(mainMod .. " + w", hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleControls"))
hl.bind(mainMod .. " + Escape", hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleControls"))
hl.bind(mainMod .. " + SHIFT + v",
    hl.dsp.exec_cmd("bash -lc 'cliphist list | fuzzel --dmenu | cliphist decode | wl-copy'"))
hl.bind(mainMod .. " + SHIFT + n",
    hl.dsp.exec_cmd("bash -lc 'mkdir -p \\"$HOME/Documents\\" && touch \\"$HOME/Documents/Infinity-Notes.txt\\" && xdg-open \\"$HOME/Documents/Infinity-Notes.txt\\"'"))
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleLauncher"))
hl.bind(mainMod .. " + CTRL + ALT + W",
    hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleOverview"))
hl.bind(mainMod .. " + CTRL + TAB",
    hl.dsp.exec_cmd("quickshell --config infinity ipc call infinity toggleOverview"))

"""
    return bindings[:start] + replacement + bindings[end:]


def replace_recording_bindings(bindings: str) -> str:
    replacements = {
        'hl.dsp.exec_cmd("ags request screenrecord now")':
            'hl.dsp.exec_cmd(recordingToggle)',
        'hl.dsp.exec_cmd("ags request screenrecord area")':
            'hl.dsp.exec_cmd(recordingToggle .. " --area")',
    }
    declaration = 'local recordingToggle = scriptsDir .. "/infinity-screenrecord-toggle.sh"\n'
    marker = 'local statusBar = scriptsDir .. "/bar.sh"\n'
    old_count = sum(bindings.count(old) for old in replacements)
    new_count = bindings.count('hl.dsp.exec_cmd(recordingToggle)')
    if old_count == 2:
        for old, new in replacements.items():
            if bindings.count(old) != 1:
                raise RuntimeError(f"Could not find exactly one recording binding: {old}")
            bindings = bindings.replace(old, new, 1)
        if bindings.count(marker) != 1:
            raise RuntimeError("Could not find the expected script declarations in bind.lua.")
        return bindings.replace(marker, marker + declaration, 1)
    if old_count == 0 and new_count == 1 and "recordingToggle .. \" --area\"" in bindings:
        return bindings
    raise RuntimeError("Could not find the expected screen-recording keybinds.")


def patch_hyprland(home: Path) -> None:
    config_dir = home / ".config" / "hypr" / "config"
    bind_file = config_dir / "bind.lua"
    exec_file = config_dir / "exec.lua"
    bindings = bind_file.read_text()
    bindings = replace_status_bindings(bindings)
    bindings = replace_recording_bindings(bindings)

    startup = exec_file.read_text()
    lines = startup.splitlines(keepends=True)
    clipboard_lines = [
        index for index, line in enumerate(lines)
        if "clipboard-monitor.sh" in line
    ]
    text_watcher = '    hl.exec_cmd("wl-paste --type text --watch cliphist store")\n'
    image_watcher = '    hl.exec_cmd("wl-paste --type image --watch cliphist store")\n'
    if len(clipboard_lines) == 1:
        index = clipboard_lines[0]
        lines[index:index + 1] = [text_watcher, image_watcher]
        startup = "".join(lines)
    elif (
        len(clipboard_lines) == 0
        and startup.count(text_watcher) == 1
        and startup.count(image_watcher) == 1
    ):
        pass
    else:
        raise RuntimeError("Could not find the expected clipboard history startup hook.")

    startup_command = '    hl.exec_cmd("quickshell --no-duplicate --config infinity")\n'
    if startup_command.strip() not in startup:
        marker = '    hl.exec_cmd("blueman-applet")\n'
        if startup.count(marker) != 1:
            raise RuntimeError("Could not find the expected Hyprland startup hook.")
        startup = startup.replace(marker, marker + startup_command, 1)

    bind_file.write_text(bindings)
    exec_file.write_text(startup)

    legacy_ags = home / ".config" / "ags"
    if legacy_ags.is_dir() and not legacy_ags.is_symlink():
        shutil.rmtree(legacy_ags)
    elif legacy_ags.exists() or legacy_ags.is_symlink():
        legacy_ags.unlink()


def install_files(home: Path, include_hypr_helpers: bool) -> None:
    config_target = home / ".config" / "quickshell" / "infinity"
    shutil.copytree(CONFIG_SOURCE, config_target, dirs_exist_ok=True)

    if not include_hypr_helpers:
        return

    scripts_target = home / ".config" / "hypr" / "scripts"
    scripts_target.mkdir(parents=True, exist_ok=True)
    recording_target = scripts_target / RECORDING_SOURCE.name
    shutil.copy2(RECORDING_SOURCE, recording_target)
    recording_target.chmod(0o755)


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Install Infinity Quickshell dotfiles and optional Hyprland integration."
    )
    parser.add_argument("home", type=Path)
    parser.add_argument(
        "--config-only",
        action="store_true",
        help="Install the Quickshell config without editing Hyprland files.",
    )
    args = parser.parse_args()

    home = args.home.expanduser().resolve()
    if not home.is_dir():
        raise SystemExit(f"Home directory does not exist: {home}")

    install_files(home, include_hypr_helpers=not args.config_only)
    if not args.config_only:
        patch_hyprland(home)


if __name__ == "__main__":
    main()
