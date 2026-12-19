# Antigravity Usage

A Ryoku shell bar plugin (`agy-usage`) for the `topbarGlyph` host that displays
Antigravity CLI (`agy`) 5-hour quota limits for **Gemini** and **Opus** directly
on the top bar, with a click-to-open detail panel showing 5-hour and weekly
limits plus reset countdowns.

## What it does

- **Service** (`service/Main.qml`): polls `bin/agy-usage` on startup and on the
  configured interval (`pollMinutes`, default 5 minutes), and updates countdown
  timers every 30 seconds without invoking `agy`.
- **Widget** (`content/Widget.qml`): renders compact `Gem` and `Opus` 5-hour
  percentages on the bar. Left-click opens the panel; right-click or
  middle-click triggers an immediate refresh.
- **Panel** (`content/Panel.qml`): shows full 5-hour and weekly quota cards for
  Gemini and Opus with progress bars, reset countdowns, last-updated status,
  and a manual **Refresh** button.
- **Helper script** (`bin/agy-usage`): invokes `agy usage --json` directly via
  argv array (no shell interpolation) and emits normalized JSON on stdout.

## What it reads and writes

- **Runs:** `bin/agy-usage` (Python 3), which executes `agy usage --json`.
- **Reads:** Only stdout from `agy usage --json` and plugin settings via
  `pluginApi.pluginSettings`.
- **Writes:** Nothing to disk. Settings are persisted by Ryoku via
  `pluginApi.saveSetting` when edited in QS Bar Settings.
- **Privileged actions:** None.

## Settings

| key           | type   | default     | description                                 |
| ------------- | ------ | ----------- | ------------------------------------------- |
| displayMode   | choice | `remaining` | Show `remaining` % (agy style) or `used` %  |
| showCountdown | toggle | `false`     | Show 5h reset countdown next to bar %       |
| pollMinutes   | int    | `5`         | Polling interval in minutes (1–60)          |

## Build, check, install

```bash
ryoku plugin validate ~/Documents/ryoku-plugins/agy-usage
ryoku plugin add ~/Documents/ryoku-plugins/agy-usage --bar --yes
```

Configure it under **QS Bar Settings > Community**.

## Author

Maxim Kuznetsov <maximkuznetsov612@gmail.com>: this plugin is community-made (`official` is false).
