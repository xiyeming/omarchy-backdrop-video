# Backdrop Video

**Different walls for every display — now with video wallpapers.**

Fork of [lgse/backdrop](https://github.com/lgse/backdrop) (MIT) for the
Omarchy Quattro shell, adding video wallpaper support and compatibility
fixes for Omarchy 4.6 / Quickshell 0.3.2.

## Differences from upstream

- **Video wallpapers**: assign `.mp4` / `.mkv` / `.mov` / `.webm` / `.m4v` / `.avi`
  per display. Rendered with QtMultimedia (`MediaPlayer` + `VideoOutput`),
  looped, muted, aspect-crop fill. The file picker accepts video formats.
- **Quickshell 0.3.2 compatibility**: removed `ScreenMoveRemap` (type not
  available in this Quickshell version).
- **GTK file picker fix**: launches `/usr/bin/python3` explicitly so a
  GTK-less Python (e.g. mise/asdf shims) earlier in `PATH` can't break the
  File dialog.
- **Omarchy 4.6 shell API**: added the `setBackground(path, withIntro)`
  shim expected by `BackgroundSwitch`, so `omarchy theme bg set` and theme
  switches keep working for unassigned displays.

## Install

```bash
omarchy plugin add <this-repo-url> --enable
omarchy plugin disable omarchy.background
omarchy restart shell
```

## Use

Click the **Backdrop** icon in the Omarchy bar. Each connected display gets
five actions: **Themes**, **File** (images *and* videos), **Solid color**,
**Gradient**, **Reset**.

IPC:

```bash
omarchy-shell -q background setForScreen DP-1 /path/to/wallpaper.mp4
omarchy-shell -q background setColorForScreen DP-4 '#111318'
omarchy-shell -q background clearForScreen DP-1
omarchy-shell -q background assignments
```

Assignments are stored in `~/.config/omarchy/backdrop/assignments.json`.

## Remove

```bash
omarchy plugin remove xiyeming.backdrop-video
omarchy plugin enable omarchy.background
omarchy restart shell
```

## External dependencies

- `qt6-multimedia` + `qt6-multimedia-ffmpeg` (installed by default on Omarchy) —
  video wallpaper playback
- `gtk4` + `python-gobject` (installed by default) — the out-of-process file
  picker (`/usr/bin/python3`)

## Notes

- Video playback uses the ffmpeg backend of Qt6 Multimedia
  (`qt6-multimedia-ffmpeg`, installed by default on Omarchy).
- The lock screen keeps using Omarchy's global current background.
- Disabling this plugin restores the stock `omarchy.background` service
  (re-enable it with `omarchy plugin enable omarchy.background`).

## License

MIT. Based on [lgse/backdrop](https://github.com/lgse/backdrop)
(© Pierre Berube, MIT), which is based on Omarchy's `omarchy.background`
plugin (© David Heinemeier Hansson, MIT). See LICENSE.
