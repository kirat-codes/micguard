# MicGuard

Keeps your Mac's default input on the built-in MacBook microphone, so Bluetooth headphones and speakers stay on high-quality playback.

## Why

When a Bluetooth audio device becomes the default input, macOS switches it to the hands-free (call) profile. Playback then drops to call quality, often 8 or 16 kHz mono. MicGuard switches the input back to the built-in microphone whenever it changes, so the Bluetooth device stays in its high-quality playback mode. The output device is never touched.

## How it works

- A small Swift program (`src/MicGuard.swift`) registers Core Audio listeners for "default input changed" and "device list changed".
- When either fires, it waits 0.5 s for macOS to finish switching, then sets the built-in mic (found by transport type, not by name) as the default input if it isn't already.
- It is event-driven: no polling, no timers while idle.
- It runs as a per-user launch agent: it starts at login, restarts if it exits, and runs at background priority.

Measured on an M-series MacBook Air: 60 KB binary, about 3.5 MB of memory, 0% CPU and 0 wakeups while idle. The log is capped at 256 KB.

## Install

Requires the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/Kirat0201/micguard.git
cd micguard
./install.sh
```

The program goes to `~/Library/Application Support/MicGuard/` and the agent to `~/Library/LaunchAgents/local.micguard.plist`. Each switch is logged to `~/Library/Application Support/MicGuard/micguard.log`.

## Use a different mic temporarily

```bash
launchctl bootout gui/$(id -u)/local.micguard
```

Run `./install.sh` again to turn it back on.

## Uninstall

```bash
./uninstall.sh
```

## Tests

End-to-end tests run against the installed agent:

```bash
./tests/run.sh
```

They check that the agent is running, that every other input device is switched back to the built-in mic, that the default and system output stay unchanged, that 20 rapid switches settle correctly, and that the agent restarts after being killed. An optional Bluetooth reconnect test runs when `blueutil` is installed and `BT_DEVICE` is set to the device's address.

## License

MIT
