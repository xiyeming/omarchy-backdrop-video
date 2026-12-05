# Backdrop Video

[English](README.md) | [简体中文](README.zh-CN.md)

**Different walls for every display — now with video wallpapers.**

Per-display wallpapers for the Omarchy Quattro shell: assign a different
image **or video** to each connected monitor, with the stock Omarchy
background as the global fallback. Forked from
[lgse/backdrop](https://github.com/lgse/backdrop) (MIT), updated and fixed
for Omarchy 4.6 / Quickshell 0.3.2.

![preview](preview.png)

## Features

- **Per-display assignment** — every connected monitor gets its own
  wallpaper: images, solid colors, gradients, or videos.
- **Video wallpapers** — `.mp4` `.mkv` `.mov` `.webm` `.m4v` `.avi`,
  rendered with QtMultimedia (`MediaPlayer` + `VideoOutput`): looped,
  muted, aspect-crop fill.
- **Install and go** — on load the plugin automatically disables the stock
  `omarchy.background` service (live, via the shell IPC — no restart
  needed), so it never double-renders over your assignments. If an
  Omarchy update re-enables the stock service, the plugin disables it
  again on the next shell start.
- **Remembers by output name** — assignments survive reboots and monitor
  reconnects, stored in `~/.config/omarchy/backdrop/assignments.json`.
- **Theme friendly** — the stock background remains the fallback for
  unassigned displays, so `omarchy theme bg set` and theme switches keep
  working.

## Requirements

Installed by default on Omarchy — listed here for completeness:

| Dependency | Purpose |
|---|---|
| `qt6-multimedia` + `qt6-multimedia-ffmpeg` | Video wallpaper playback |
| `gtk4` + `python-gobject` | Out-of-process file picker (`/usr/bin/python3`) |
| Omarchy 4.6+ with the Quattro shell (Quickshell 0.3.x) | Runtime |

## Install

```bash
omarchy plugin add https://github.com/xiyeming/omarchy-backdrop-video --enable
omarchy restart shell
```

That's it — the plugin takes over the background automatically. Both the
stock `omarchy.background` shell plugin **and** the `owed.service`
wallpaper-engine daemon are disabled for you.

## Usage

Click the **Backdrop** icon in the Omarchy bar. Each connected display
gets a card with five actions:

| Action | What it does |
|---|---|
| **Themes** | Pick a background from any installed Omarchy theme |
| **File** | Pick any image **or video** from disk |
| **Solid** | Solid color (presets, hex input, eyedropper via `hyprpicker`) |
| **Gradient** | One of 380+ uiGradients presets with custom angle |
| **Reset** | Return this display to the global Omarchy background |

### IPC

```bash
# Assign a wallpaper (image or video) to one display
omarchy-shell -q background setForScreen DP-1 ~/Pictures/wall.mp4

# Solid color / gradient for one display
omarchy-shell -q background setColorForScreen DP-4 '#111318'

# Clear one display (falls back to the global background)
omarchy-shell -q background clearForScreen DP-1

# Show current assignments as JSON
omarchy-shell -q background assignments

# Global fallback (displays without an assignment follow this)
omarchy theme bg set ~/Pictures/whatever.png
```

## How it works

- Drawn as `WlrLayershell` background-layer surfaces, one per display —
  no swaybg, no extra daemons.
- The stock `omarchy.background` is disabled automatically on load (see
  Features). To get it back manually:
  `omarchy plugin enable omarchy.background`.
- Assignments are keyed by connector name (`DP-1`, `HDMI-A-1`) and stored
  in `~/.config/omarchy/backdrop/assignments.json`.
- The lock screen keeps using Omarchy's global current background.
- On load, a small guard disables the two stock background providers —
  the `omarchy.background` shell plugin and the `owed.service` daemon
  (`systemctl --user disable --now owed.service`) — so they never draw
  over your assignments.

## Remove

```bash
omarchy plugin remove xiyeming.backdrop-video
omarchy plugin enable omarchy.background
systemctl --user enable --now owed.service
omarchy restart shell
```

## Troubleshooting

- **Video shows black** — the file's codec needs the ffmpeg backend;
  H.264/H.265/VP9 in mp4/mkv/webm work out of the box on Omarchy.
- **Both screens show the same image again after an update** — an update
  re-enabled the stock background providers; restart the shell
  (`omarchy restart shell`) and the plugin's guard disables them again.
- **File dialog does not open** — make sure `python-gobject` and `gtk4`
  are installed and `/usr/bin/python3` can import `gi`.

## Differences from upstream (lgse/backdrop)

- Video wallpaper rendering and video support in the file picker.
- `ScreenMoveRemap` removed (type not available in Quickshell 0.3.2).
- The file picker launches `/usr/bin/python3` explicitly so a GTK-less
  Python from a version manager (mise/asdf) earlier in `PATH` cannot
  break the dialog.
- `setBackground(path, withIntro)` shim for the Omarchy 4.6
  `BackgroundSwitch` API, so theme switches keep working.
- Auto-disable guard for the stock `omarchy.background` service.

## License

MIT. Based on [lgse/backdrop](https://github.com/lgse/backdrop)
(© Pierre Berube, MIT), which is based on Omarchy's `omarchy.background`
plugin (© David Heinemeier Hansson, MIT). See [LICENSE](LICENSE).
