# Battery Power (W) for DankMaterialShell (DMS)

A lightweight, update-safe **DankMaterialShell (DMS)** widget plugin that displays live battery discharge/charge wattage (`W`) alongside a **Power-Sense** style animated battery capsule.

Unlike shell-patching approaches that override `DMS_SHELL_DIR`, this runs as a standard DMS plugin and stays intact across DMS updates.

<p align="center">
  <img src="assets/bar-pill.png" alt="Battery Power DMS bar widget discharging" />
  &nbsp;&nbsp;
  <img src="assets/bar-pill-charging.png" alt="Battery Power DMS bar widget charging with DMS theme accent" />
</p>

## Features

- **Always-visible live wattage (`W`)** — reads directly from Linux `sysfs` (`power_now`, `status`, `capacity`, `online`) via `FileView` with zero subprocess polling and automatic fallback to `BatteryService` (UPower).
- **Power-Sense animated battery capsule** — iOS/phone-style rounded capsule with:
  - Synchronized **two-tone inverse color reveal** (text & bolt invert cleanly across the fill edge).
  - Pulsing vector charging bolt (matching DMS's `BatteryMeter` shape, respects `Theme.reduceMotion`).
  - Smooth expand/collapse transition when set to charging-only mode.
  - Adaptive contrast for both **Light Mode** and **Dark Mode**.
- **Load-based color coding** — DMS accent (`Theme.primary`) when charging (`+`), neutral during normal discharge (`-`), `Theme.warning` / `Theme.error` above configurable discharge thresholds.
- **No nested pill background in Dynamic Island / Notch** — properly forwards `widgetBackground` from `SurfaceWidgetHost` to internal `BasePill` elements.
- **Click popout telemetry** — hero readout with larger capsule, remaining time, charge (`%` & `Wh`), voltage (`V`), current (`A`), battery health (`%`), cycle count, and active power profile.
- **Portable AC adapter detection** — automatically checks `AC`, `ACAD`, and `AC0`, or accepts a custom `acAdapterName`.

## Installation

1. Clone this repository into your DMS plugins directory:

   ```bash
   git clone <repository-url> ~/.config/dms/plugins/batteryPower
   ```

2. Rescan or enable the plugin in DMS:

   ```bash
   dms ipc call plugins enable batteryPower
   ```

   *(If DMS was already running when the directory was created, run `dms restart` if it does not appear immediately.)*

3. Add **Battery Power (W)** (`batteryPower`) to your bar (e.g. `rightWidgets`, replacing the built-in `battery` widget) or to your Dynamic Island layout via DMS Settings or `~/.config/dms/settings.json`:

   ```json
   { "id": "batteryPower", "enabled": true }
   ```

## Configuration

All options are configurable directly from the DMS plugin settings UI:

| Setting | Default | Description |
| --- | --- | --- |
| `showCapsule` | `true` | Show the animated Power-Sense battery capsule next to wattage |
| `capsuleOnlyWhenCharging` | `false` | Hide the capsule on battery and slide it in only while plugged in / charging |
| `showSign` | `true` | Display `-` when discharging and `+` when charging |
| `showIcon` | `true` | Show fallback bolt/power icon when the capsule is hidden |
| `colorByLoad` | `true` | Color-code high discharge wattage (`Theme.warning` / `Theme.error`) and charging (`Theme.primary`) |
| `decimals` | `1` | Decimal places for wattage readout (`0`–`2`) |
| `refreshIntervalSec` | `2` | Sysfs polling interval in seconds (`1`–`10`) |
| `batteryName` | `BAT0` | Device name under `/sys/class/power_supply/` |
| `acAdapterName` | `""` | Optional AC adapter name under `/sys/class/power_supply/` (auto-detects `AC`, `ACAD`, `AC0`) |

## Credits

- Animated two-tone battery capsule inspired by [Power-Sense](https://github.com/maxx-bruh/Power-Sense) (MIT License).
- Built for [DankMaterialShell (DMS)](https://github.com/duxlabs-dev/dux-shell).

## License

MIT — see [LICENSE](LICENSE).
