# hypr-dots — liquid glass shell for Hyprland

A [Quickshell](https://quickshell.org) desktop shell for Hyprland, built around Apple-style **liquid glass**: real refraction instead of a flat blur, springy animations, and a live "Dynamic Island" at the top of the screen.

> **Languages:** English and Russian. The shell follows `$LANG` (`ru_*` → Russian, anything else → English); switch it in Settings → Appearance → Language. Translations live in `quickshell/Tr.qml` — PRs with new languages welcome.

<!-- Screenshots / GIF: docs/ -->

## Features

- **Liquid glass everywhere.** The bar, island, launcher, OSD, menus and settings refract what is behind them, with lens edges and chromatic dispersion. With the optional [compositor plugin](#optional-compositor-plugin), Hyprland draws the glass itself (live, in screen recordings too). Without it, the shell renders the glass on its own.
- **Live island** (top centre):
  - notifications, with a wave that ripples across the desktop *under* the shell;
  - now playing: cover art, progress, controls, and an equalizer tinted with the cover colour;
  - synced song lyrics in the pill, with karaoke word fill (optional, see [LyrX](#lyrx-lyrics-optional));
  - timer;
  - calendar.
- **Centre panel** (`Super+N`): player, shelf, timer, calendar and notification history. Each widget can be turned on or off, and the panel scrolls when it gets long.
- **Shelf**, like Yoink / Dropover on macOS:
  - drag files, images and links from websites, or text onto the island and they stay at hand;
  - drag them back out into any app;
  - `Super+D` parks the active window on the shelf, and a click brings it back.
- **Launcher** (`Alt+Space`). It fuzzy-matches letters in order: "tlg" finds Telegram.
- **Power menu** (`Super+Esc`) with a full-screen "sweep" transition.
- **Settings app** (`Super+I`):
  - wallpapers with animated transitions;
  - glass tuning and window transparency;
  - light / dark theme and accent colour;
  - island options;
  - keybindings cheatsheet;
  - test buttons for every effect.
- **Workspace dots.** A liquid blob flows between them.
- **Screenshots** freeze the screen at the moment of the key press, the way KDE does (`Super+Shift+S`, `Print`).
- **Game-aware.** Effects simplify automatically when a game or a fullscreen window is focused.

## Requirements

| | |
|---|---|
| **Required** | Hyprland **0.57+** (Lua config: `hyprland.lua`) and Quickshell **0.3+** |
| **Wallpapers** | [awww](https://codeberg.org/LGFae/awww) |
| **Lock / idle** | hyprlock, hypridle |
| **Screenshots** | grim, slurp, satty, hyprpicker |
| **Clipboard** | wl-clipboard, cliphist |
| **Media** | playerctl (the player itself works through MPRIS) |
| **Shelf** | curl, file, python3 |
| **Misc** | xdg-terminal-exec, dolphin, zenity, hyprpolkitagent |
| **Fonts** | SF Pro (the UI falls back to your default sans) and Hack Nerd Font |

Qt apps take their theme from KDE settings (`QT_QPA_PLATFORMTHEME=kde`). Without KDE, use `qt6ct`; see `uwsm/env-hyprland`.

## Install

```sh
git clone <this repo> ~/src/hypr-dots
cd ~/src/hypr-dots
./install.sh --dry-run   # see what will happen
./install.sh
```

`install.sh` only touches `~/.config` and `~/.local`, and backs up everything it replaces to `~/.local/state/hypr-dots/`. It installs:

- `~/.config/quickshell`;
- `~/.config/hypr/{hyprland.lua,hypridle.conf,hyprlock.conf}`;
- the helper scripts `qs-run`, `hypr-wall` and `shot` into `~/.local/bin`.

Your own settings go into `~/.config/hypr/rules.lua`: monitors, autostart, extra binds. It is created from `rules.example.lua` once and never overwritten. NVIDIA users should uncomment the block in `~/.config/uwsm/env-hyprland`.

Then log in to **Hyprland (uwsm-managed)**.

## Optional: compositor plugin

[hypr-liquid-glass](https://github.com/nevernight1337-dev/hypr-liquid-glass) is a Hyprland plugin that draws the liquid glass inside the compositor:

- the glass is live, with no screenshots of the screen;
- it shows up in OBS and screen sharing;
- the notification wave bends windows *under* the shell.

Build it into `~/src/hypr-liquid-glass` (see its README): `hyprland.lua` loads `~/src/hypr-liquid-glass/liquid-glass.so` if the file exists. Otherwise everything still works.

## LyrX lyrics (optional)

[LyrX](#) *(link coming)* is a music player with synced lyrics. When it is running, the island shows the current lyric line with word-by-word fill. LyrX writes `$XDG_RUNTIME_DIR/lyrx/{song,clock}.json`. Without it, the island simply shows the clock. Cover colours, the equalizer and controls work with any MPRIS player.

## Keybindings

| Keys | Action |
|---|---|
| `Super+W` / `Super+Enter` | Terminal |
| `Super+E` | Files |
| `Super+B` | Browser |
| `Alt+Space` | Launcher |
| `Super+N` | Island: calendar, shelf, notifications |
| `Super+D` | Put window on the shelf |
| `Super+I` | Shell settings |
| `Super+Esc` | Power menu |
| `Super+L` | Lock |
| `Super+Q` | Close window |
| `Super+F` / `Super+M` | Fullscreen / maximize |
| `Super+V` | Float / tile |
| `Super+1…9` | Workspace |
| `Super+Shift+1…9` | Move window to workspace |
| `Super+S` / `Super+Alt+S` | Scratchpad / send window there |
| `Super+Shift+S` | Screenshot area → clipboard |
| `Print` / `Shift+Print` | Screenshot area / screen → editor |
| `Super+Shift+V` | Clipboard history |
| `Super+Shift+C` | Color picker |

The full list is in Settings → Keys.

## Credits

The glass, wave and sweep shaders are ported from MIT-licensed work by Bilal Abdullah Gürşen ([liquid-glass](https://github.com/bilalgursen/liquid-glass)), Noman Ijaz (GlimmScope) and Jakub Antalik (Distortion Waves). See [THIRD-PARTY.md](THIRD-PARTY.md).

## License

MIT, see [LICENSE](LICENSE).
