# Omark Meter

Robik-inspired desktop widget suite for Omarchy (Hyprland + Quickshell) — renders on the desktop **Background** layer as a `PanelWindow` per monitor.

![Omark Meter preview](preview.png)

## Features

*   **Hero Clock:** Translucent `HH:mm` (24h, minute-precision) using **Montserrat SemiBold 600** with script weekday overlay (**Freehand** OFL font) and `D MMMM YYYY` date.
*   **Weather Widget:** Top-left weather conditions and temperature with condition icons.
*   **Media Widget:** Top-right active media player ticker (powered by `dbus-python` MPRIS integration, compatible with Brave, YouTube Music, VLC, etc.).
*   **Dynamic System Metrics:** CPU, RAM, Network up/down throughput, and automatic universal physical disk detection (`nvme*`, `sd*`, `vd*`, etc.) displaying usage sizes and meters arranged in a clean grid.
*   **Live Audio Visualizer:** Bottom 60-band log-spaced FFT real-time audio visualizer streaming from PipeWire/PulseAudio sink monitors (`parec` + `numpy`).
*   **Theme Integration:** Fully follows your active theme's `Color.accent` live.
*   **Desktop Gestures:** Double-click background (left for theme background switcher, right for theme switcher).
*   **Settings Panel:** Click the gear in the bar (or press **Ctrl + double-click** on the desktop) to show or hide widgets and choose the clock, script and UI fonts.

## Install

```bash
# manual
mkdir -p ~/.config/omarchy/plugins/george.omarkmeter
cp -r assets *.qml *.py manifest.json ~/.config/omarchy/plugins/george.omarkmeter/
quickshell ipc -p /usr/share/omarchy/shell call shell rescanPlugins
# or via helper
omarchy plugin add https://github.com/Compourri/omarkmeter.git --enable --yes
```

## Settings

The settings panel is part of the plugin and runs in the existing Omarchy
shell process — there is no second Quickshell instance and nothing to start
separately.

Open it with any of:

*   **Click the Omark Meter gear in the bar.** It opens and closes the panel.
*   **Ctrl + double-click** the desktop background.
*   `omarchy-shell george.omarkmeter settings` — open (does not toggle).
*   `omarchy-shell george.omarkmeter toggle` — open or close.
*   `omarchy-shell shell toggle george.omarkmeter '{}'` — the generic shell route.

The existing plain double-click gestures are unchanged.

If the gear is not on your bar yet, add it with:

```bash
omarchy bar put george.omarkmeter
```

It can be moved or removed like any other bar widget through Omarchy's bar
configuration; the settings panel remains available through the other routes.

A keybind is optional, for example in your Hyprland config:

```ini
bind = SUPER, O, exec, omarchy-shell george.omarkmeter settings
```

### Widgets

Each widget has its own switch:

| Setting | Widget |
|---|---|
| Weather | Weather conditions and temperature |
| Media | Now-playing artist and title |
| System monitor | CPU, RAM, network and disk usage |
| Audio visualizer | Bottom frequency bars |

The clock is always shown. Disabling a widget unloads it, which removes its
screen space, its timers and its Python helper process right away. The audio
visualizer also stops its `parec` capture. Re-enabling starts a fresh widget;
nothing else is affected.

### Typography

Three font pickers are filled from the fonts installed on the system, plus the
two bundled Omarkmeter families:

*   **Main clock** — the large `HH:mm` display (default **Montserrat**).
*   **Script overlay** — the weekday script (default **Freehand**).
*   **General UI** — weather, media and system monitor text (default **Montserrat**).

Each picker has a live preview. Changes are written immediately and reach every
monitor without a reload. If a configured font is later uninstalled, the widget
falls back to the matching Omarkmeter font and the panel says so.

The bundled fonts stay available as choices:
`assets/Montserrat-SemiBold.otf` and `assets/Freehand-Regular.ttf`.

### Where settings live

`~/.config/omarkmeter/settings.json`

```json
{
  "version": 1,
  "widgets": {
    "weather": true,
    "media": true,
    "metrics": true,
    "visualizer": true
  },
  "fonts": {
    "clock": "Montserrat",
    "script": "Freehand",
    "ui": "Montserrat"
  }
}
```

The file is written with atomic saves. Missing values, malformed JSON and
removed fonts fall back to these defaults rather than breaking the desktop.
Unknown keys are preserved when Omarkmeter saves, so a hand edit or a future
setting is not discarded.

### Restore defaults

Use **Reset to defaults** at the bottom of the panel, or delete the file:

```bash
rm ~/.config/omarkmeter/settings.json
```

The running widgets fall back to the defaults immediately. If the file is
recreated later by a settings change, it starts from those defaults again.

## Layout Knobs

*   `RobikClock.qml`: `heroSize`, `scriptSize`, `heroOpacity`, `heroColor`, `dividerWidth`
*   `Clock.qml`: `offsetX/Y` offsets to shift off-center.

## Plugin Spec

*   `id: george.omarkmeter` — `name: Omark Meter`
*   `kinds: [service, bar-widget, panel]`
*   `entryPoints.service: Clock.qml` — background clock and desktop IPC
*   `entryPoints.barWidget: BarWidget.qml` — the bar cog that opens settings
*   `entryPoints.panel: SettingsPanel.qml` — on-demand settings panel
*   Fonts: `assets/Freehand-Regular.ttf` (OFL), `assets/Montserrat-SemiBold.otf` (OFL)

## Dependencies

*   Omarchy 4.5 / 4.6+ with its `omarchy-shell` (Quickshell) process.
*   `python3` for the weather, media, metrics and audio helpers.
*   `numpy` for the audio visualizer FFT.
*   `dbus-python` for the MPRIS media ticker.
*   `pactl` and `parec` (PipeWire/PulseAudio) for the visualizer.
*   `notify-send` (optional) for helper failure notices.

Missing helpers or packages only disable the widget that needs them; the clock
and the rest keep running.

## Remove

```bash
omarchy plugin remove george.omarkmeter
rm -f ~/.config/omarkmeter/settings.json
```

Removing the plugin unloads its service and widgets. The settings file is
outside the plugin directory, so delete it separately if you want a clean slate.

## License

MIT — see `LICENSE` (fonts have their own licenses).
