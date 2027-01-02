# Experimental Infinity Quickshell dotfiles

This is a work-in-progress configuration retained for future testing. It is not used or packaged by the Infinity Linux ISO; the ISO currently uses the Quickshell configuration from [EvansOgala/ArchEclipse](https://github.com/EvansOgala/ArchEclipse).

## Features

- Per-monitor Hyprland workspace bar, application search, overview, and quick controls.
- Work, Gaming, and Chill focus modes with optional workspace assignments and DND.
- Notification toasts and history, bounded to 40 tracked notifications.
- Now card with a manual weather lookup, short timers, a calendar, playerctl controls, and on-demand memory/load stats.
- Manual BTC/ETH/SOL price refresh, safe-only Danbooru search, and MangaDex title lookup. Search results are text-only and open externally; the shell does not download preview images.
- An optional OpenRouter-compatible chat panel. Prompts are sent only when you press Send. Its API key is held for the current panel session and passed to the request process through its environment; it is not written to settings.

Network-backed features run only after you press Search or Refresh. The small Python helper uses the standard library, has request timeouts and a 1 MB response limit, and exits after each request. Panels are loaded on demand, and no image gallery or persistent response cache is maintained. These choices reduce idle work and retained data; actual memory use still depends on the system and notification clients.

Only one process can own the Freedesktop notification service. If mako, swaync, or another daemon is already running, Quickshell will log that it could not register and its notification history/toasts will not receive events until the other owner is stopped.

Run the local helper and installer tests from the repository root:

```bash
python3 -m unittest discover -s dotfiles/tests
```

## Test without changing your home configuration

From the repository root, install a temporary copy and run it with an isolated Quickshell config directory:

```bash
test_home="$(mktemp -d)"
python3 dotfiles/install-overlay.py --config-only "$test_home"
XDG_CONFIG_HOME="$test_home/.config" XDG_CACHE_HOME="$test_home/.cache" quickshell --config infinity
```

Stop Quickshell with `Ctrl+C`, then remove only the temporary directory created above:

```bash
rm -r "$test_home"
```

The temporary copy may still use the current Wayland session and launch external desktop applications. Network access is used only when a network feature is requested.

## Install for the current user

For a standalone Quickshell install that does not edit Hyprland:

```bash
python3 dotfiles/install-overlay.py --config-only "$HOME"
```

To also install the screen-recording helper and patch the expected ArchEclipse-derived Hyprland `bind.lua` and `exec.lua` files:

```bash
python3 dotfiles/install-overlay.py "$HOME"
```

The full overlay expects `~/.config/hypr/config/{bind.lua,exec.lua}` and the original keybind/startup markers. Review those files first and keep a backup. The installer stops with an error if those expected sections are missing. This experimental overlay is not invoked by the ISO build or first-user setup.

## Optional chat credentials

You can enter an OpenRouter API key in the chat panel for the current session, or export `OPENROUTER_API_KEY` before starting Quickshell and leave the key field empty. The selected model name is saved; the key is not. Avoid sending sensitive content to an external model provider.
