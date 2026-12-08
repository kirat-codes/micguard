# MicGuard

**Stop your Mac from switching to the Bluetooth headset mic, so AirPods, headphones and Bluetooth speakers keep high-quality sound.**

MicGuard is a tiny macOS background agent that keeps the default input on the built-in MacBook microphone. Your Bluetooth device stays the output, in full stereo quality.

![macOS](https://img.shields.io/badge/macOS-12%2B-black) ![Swift](https://img.shields.io/badge/Swift-5-orange) ![License: MIT](https://img.shields.io/badge/license-MIT-blue) ![Size](https://img.shields.io/badge/binary-60%20KB-green)

## The problem

You connect AirPods, boAt, Noise, Sony, Bose, JBL or any other Bluetooth headphones, earbuds or speaker to your Mac, and the sound turns muffled, tinny or low quality, like a phone call.

This happens because macOS makes the Bluetooth device the **input (microphone)** as well as the output. Using a Bluetooth mic forces the device out of the high-quality A2DP profile into the hands-free (HFP) call profile:

| | Bluetooth mic in use (HFP) | Built-in mic in use (A2DP) |
| --- | --- | --- |
| Output quality | 8 to 16 kHz, mono | 44.1 to 48 kHz, stereo |
| Sounds like | A phone call | Normal music |

Changing the input in **System Settings > Sound** fixes it, but macOS switches it back every time the device reconnects.

## The fix

MicGuard watches for audio device changes and switches the input back to the built-in mic each time. The output device is never touched.

```
2026-12-07 06:40:39 input AirPods Pro -> MacBook Air Microphone (status 0)
```

- **Automatic:** starts at login and runs in the background.
- **Event-driven:** reacts to macOS audio notifications. No polling, no timers.
- **Lightweight:** 60 KB binary, about 3.5 MB of memory, 0% CPU and 0 wakeups while idle.
- **Output untouched:** only the default input is changed.
- **No dependencies:** one Swift file using Apple's Core Audio framework.

## Install

Requires the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/Kirat0201/micguard.git
cd micguard
./install.sh
```

That's it. Connect your Bluetooth device and the input stays on the MacBook microphone.

Installed files:

- Program: `~/Library/Application Support/MicGuard/micguard`
- Launch agent: `~/Library/LaunchAgents/local.micguard.plist`
- Log of every switch (capped at 256 KB): `~/Library/Application Support/MicGuard/micguard.log`

## Usage

Pause MicGuard, for example to take a call on the headset mic:

```bash
launchctl bootout gui/$(id -u)/local.micguard
```

Turn it back on:

```bash
./install.sh
```

Uninstall completely:

```bash
./uninstall.sh
```

## How it works

1. `src/MicGuard.swift` registers Core Audio property listeners for "default input device changed" and "device list changed".
2. When either fires, it waits 0.5 s for macOS to finish its own switch.
3. It finds the built-in microphone by transport type (not by name, so it works on any MacBook model and language) and sets it as the default input if it is not already.
4. launchd runs it as a per-user agent at background priority, starts it at login and restarts it if it exits.

## Tests

End-to-end tests run against the installed agent:

```bash
./tests/run.sh
```

They check that:

- the agent is running and the input is on the built-in mic
- every other input device is switched back to the built-in mic
- the default output and system output stay unchanged
- 20 rapid input changes settle on the built-in mic
- the agent restarts after being killed and keeps working

An optional Bluetooth reconnect test runs when [`blueutil`](https://github.com/toy/blueutil) is installed and `BT_DEVICE` is set to the device's Bluetooth address.

## FAQ

**Why do my AirPods sound bad on my Mac?**
The AirPods mic is being used as the input, which switches them to the low-quality call profile. MicGuard keeps the input on the MacBook mic.

**How do I stop my Mac from switching the microphone to my Bluetooth headphones?**
Install MicGuard. macOS has no built-in setting to keep a fixed default input.

**Does it work with Bluetooth speakers?**
Yes. Any Bluetooth device with a mic (speakers, headphones, earbuds, headsets) has the same problem and the same fix.

**Does it work with boAt and Noise speakers and earbuds?**
Yes. boAt Stone and Airdopes, Noise Buds and other boAt and Noise devices have a built-in mic, so macOS switches them to call quality on a Mac. MicGuard keeps them on high-quality audio. It works with any brand.

**Does it change my output device?**
No. MicGuard only changes the default input.

**Does it work on a Mac without a built-in mic (Mac mini, Mac Studio, Mac Pro)?**
It runs, but has nothing to switch to, so it does nothing.

**Does it work with USB and wired headsets?**
Yes. MicGuard keeps the default input on the built-in mic whenever macOS switches to another device, whether it connects over Bluetooth, USB or a 3.5 mm jack.

**How do I uninstall it?**
Run `./uninstall.sh` from the repo folder. It removes the background agent and leaves your audio settings as they are.

**Will it drain the battery?**
No. It sleeps until macOS reports an audio device change and uses no CPU while idle.

## License

MIT
