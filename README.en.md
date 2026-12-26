# Hex Voice Toggle

[Português](README.md) | **English**

A native **KDE Plasma 6** widget to control Hex dictation directly from the panel.

The widget shows a single round microphone button with no popup and mirrors Hex's real state through the official CLI. A click — or the configurable global shortcut — starts and stops capture using the same command every time: `hex dictation toggle --json`.

## Features

- **Compact round button**: a filled circle in the real state color with a white microphone icon in the center.
- **No popup**: clicking the button only toggles dictation; no window or panel is opened.
- **Colors based on Hex's real state**:
  - **Green** (`#27ae60`): Hex idle and listener running.
  - **Red** (`#da4453`): recording or transcribing.
  - **Gray** (`#7f8c8d`): unavailable, unknown, CLI missing, Hex closed, listener stopped, or invalid response.
- **Official Plasma global shortcut**: configurable in **Configure Hex Voice Toggle… → Keyboard Shortcuts** (suggested default: `Meta+Alt+H`).
- **Adjustable size**: button diameter from 24 to 64 px (default 48 px), with a dedicated **Appearance** settings page.
- **Asynchronous execution**: does not block Plasma and prevents concurrent toggle processes.
- **Error handling**: shows a gray state and a tooltip message when the CLI fails, times out, or returns invalid data.
- **Per-user local installation**: no administrator privileges required.

## States

| State | Color | Condition |
| --- | --- | --- |
| Ready | Green | `capture.state == "idle"` and `listener.running == true` |
| Active | Red | `capture.state == "recording"` or `"transcribing"` |
| Unavailable | Gray | Any other situation, including failure or an unconfirmed state |

The widget never turns green without a valid response from `hex status --json`.

## Requirements

- KDE Plasma 6 (tested on Kubuntu 26.04, Plasma 6.6.7, Wayland session).
- Hex 3.9.1 or compatible, with the `hex` CLI available in Plasma's `PATH`.
- `kpackagetool6` for installation.
- `qdbus6` only for the optional `configure-panel.sh` script.

The widget does **not** start, stop, or restart Hex, and it does **not** change Hex settings.

## Installation

```bash
git clone https://github.com/SM-Projetos/Hex_Voice_Toggle.git
cd Hex_Voice_Toggle
./install.sh
```

The script installs or updates the package at:

```text
~/.local/share/plasma/plasmoids/org.hex.voicetoggle
```

### Add to the panel

1. Right-click the Plasma panel.
2. Choose **Add Widgets…**.
3. Find **Hex Voice Toggle** and drag it onto the panel.

Alternatively, the script below adds the widget to the first panel and sets the default global shortcut (`Meta+Alt+H`):

```bash
./configure-panel.sh Meta+Alt+H
```

## Usage

- **Click the button**: starts capture when Hex is idle and stops it when recording.
- **Global shortcut**: performs exactly the same action as the button.
  - Configure it in: right-click the widget → **Configure Hex Voice Toggle…** → **Keyboard Shortcuts**.
  - The script's default shortcut is `Meta+Alt+H`. It does not replace Hex's own shortcut (`Meta+Z`).
- **Hover tooltip**: shows the current state, toggle progress, and configured shortcut.

## Widget settings

Right-click the widget → **Configure Hex Voice Toggle…**:

- **Appearance**: adjusts the round button diameter from 24 to 64 px, with a live preview.
- **Keyboard Shortcuts**: sets the official Plasma global shortcut.

Persisted settings:

- `buttonSize` (integer, default `48`): button diameter in pixels.
- `hexBinary` (string, default `hex`): Hex CLI name in `PATH` or absolute path.

## How it works

- The visual state comes exclusively from the output of `hex status --json`.
- Toggling uses exclusively `hex dictation toggle --json`.
- Commands run asynchronously through Plasma's `executable` `DataSource`.
- At most one toggle runs at a time; repeated triggers while it is running are ignored.
- Polling is adaptive: slower while idle, faster while recording/transcribing, and accelerated confirmation after a toggle.
- Timeouts prevent a stuck CLI from leaving the widget in a stale state.
- The global shortcut uses the applet's `Plasmoid.globalShortcut` property and `Plasmoid.onActivated` signal, the same mechanism used by Plasma's shortcuts page.

## Project structure

```text
.
├── LICENSE
├── README.en.md
├── README.md
├── configure-panel.sh
├── install.sh
└── org.hex.voicetoggle/
    ├── metadata.json
    └── contents/
        ├── config/
        │   ├── config.qml
        │   └── main.xml
        └── ui/
            ├── main.qml
            └── config/
                └── ConfigAppearance.qml
```

## Uninstallation

1. Remove the widget from the panel via its context menu.
2. Remove the package:

```bash
kpackagetool6 --type Plasma/Applet --remove org.hex.voicetoggle
```

## Limitations

- Requires Plasma 6; not compatible with Plasma 5.
- Depends on the Hex CLI and running service to display the real state.
- If Hex's listener is stopped, the widget turns gray instead of green.
- Transcription and history remain displayed and managed by Hex itself.

## License

GPL-3.0-or-later. See the [`LICENSE`](LICENSE) file.
