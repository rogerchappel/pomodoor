<p align="center"><img src="docs/icon.png" width="128" alt="A pixel door with a tomato on it"></p>

# Pomodoor

A Pomodoro timer for your door. Pick a status or start a focus session from the Mac menu bar, and a pixel display outside your office tells everyone.

Works without a display too, as a plain menu bar timer.

## What it does

- Sets a status: recording, meeting, focus, working, break, mummy only, almost playtime or playtime. Keep it until you change it, or for a set time.
- Has Christmas, Easter, Thanksgiving and Halloween signs under **Holidays**.
- Runs focus, break and long break rounds, and shows the right sign for each.
- Can show the countdown instead of the sign, or let them take turns.
- Lets "mummy only" alternate with a busy sign.
- Plays a short 8-bit sound when the status changes.

## How the status and timer work together

The status you pick is what you're doing. The timer runs alongside it, and you can change status at any time without stopping it.

With **Keep the sign in sync with the timer** on:

- Focus rounds show your status, or "focus" if you haven't picked one.
- Breaks show the coffee break sign, then your status comes back. Breaks are 5 minutes, with 15 after every fourth round, and you can change both.
- Recording and meeting stay up through breaks, so nobody walks in on them.

With it off, the display shows only what you pick, and the timer stays in your menu bar.

## Install

Needs macOS 14 and Apple's command line tools (`xcode-select --install`).

```bash
git clone https://github.com/rogerchappel/pomodoor.git
cd pomodoor
./build.sh
cp -R Pomodoor.app /Applications/
open /Applications/Pomodoor.app
```

Look for the door in the menu bar. Open Settings there and enter the display's IP address. If [pixel-sign-skill](https://github.com/rogerchappel/pixel-sign-skill) is set up on the same Mac, the address is filled in for you. Allow local network access if macOS asks.

## Displays

| Display | Status |
|---|---|
| Ulanzi TC002 (Pixbar), stock firmware | Supported |

The clock doesn't report its dial being turned, so Pomodoor can't tell if someone changes the sign there.

## Stream Deck and scripts

Pomodoor opens links, so anything on the same Mac can control it:

```bash
open "pomodoor://status/recording?minutes=30"
open "pomodoor://clear"
open "pomodoor://timer/toggle"
```

Statuses: `recording`, `meeting`, `focus`, `working`, `break`, `mummy-only`, `almost-playtime`, `playtime`, `christmas`, `easter`, `thanksgiving`, `halloween`. Timer actions: `toggle`, `start`, `pause`, `skip`, `reset`.

On a Stream Deck, add **System > Website** and paste one of the links.

## Privacy

It talks only to the display address you enter, over plain HTTP, because that is all the clock supports. No account and no tracking.

## Ideas for later

Slack status, Home Assistant, and more displays.

## Contributing

`swift test` runs the checks and needs Xcode. See [CONTRIBUTING.md](CONTRIBUTING.md).

MIT licensed. Not affiliated with Ulanzi or Elgato.
