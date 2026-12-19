<p align="center">
  <img src="brand/app-icon-1024.png" alt="Stay" width="128" />
</p>

<h1 align="center">Stay</h1>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13%2B-black?logo=apple" alt="macOS 13 or later" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT" /></a>
</p>

<p align="center">
  <b>Close the lid. Your agent keeps working.</b><br />
  A small menu-bar switch that keeps a MacBook awake with the lid closed.
</p>

<p align="center">
  <a href="https://github.com/harshit-pi/stay/releases/latest/download/Stay.dmg"><b>Download for Mac</b></a>
</p>

Shut a MacBook and it sleeps, which stops a coding agent or any long job partway through. Stay is one switch in the menu bar that keeps the Mac running with the lid closed. It works on battery, without an external monitor, and without an admin password.

## Install

[Download `Stay.dmg`](https://github.com/harshit-pi/stay/releases/latest/download/Stay.dmg), open it and drag Stay into Applications. The app is signed and notarised by Apple, so it opens without a warning. A coffee-cup icon appears in the menu bar.

Or build it yourself. You need Apple's command line tools (`xcode-select --install`):

```bash
git clone https://github.com/harshit-pi/stay.git
cd stay
./install.sh
```

## Use

Click the cup and choose **Keep Awake with Lid Closed**. The cup fills in while it is on. Close the lid and your work keeps running.

| Menu item | What it does |
| --- | --- |
| Keep Awake with Lid Closed | The main switch. Always off when Stay starts. |
| Turn Off After | Switches off after 1, 2, 4 or 8 hours, or never. |
| Turn Off Below 15% Battery | On battery, switches off at 15% and lets the Mac sleep. On by default. |
| Open at Login | Starts Stay when you log in. |

After each lid close the menu shows what happened, for example "Last lid close: awake for 3 min, 32 sec".

Stay also turns the screen off when the lid closes, and switches itself off if the Mac reports critical heat under a closed lid.

## Good to know

- **Never put a Mac in a bag while Stay is on.** A running Mac in a closed bag overheats.
- Plug in for long runs. An awake Mac under a closed lid uses about as much power as an open one doing the same work.
- If Stay is force-quit or crashes while on, the Mac may keep ignoring the lid. Open Stay again to reset it.
- Stay uses an undocumented macOS call, so a future macOS update could stop it working. The "Last lid close" line tells you if the Mac slept anyway.
- Tested on a MacBook Air (M4) running macOS 27.2. The download also runs on Intel Macs, where it is untested.

## How it works

macOS decides whether to sleep on lid close in its power manager. Stay asks the power manager to skip that sleep, using the same call macOS's own power daemon makes, and holds a standard assertion against idle sleep. Tools like `caffeinate` only do the second part, which is why they don't survive a lid close. Quitting Stay puts everything back.

The whole app is two Swift files in [`Sources/`](Sources).

## Uninstall

Quit Stay from its menu, then drag it from Applications to the Trash.

## Building a release

`./release.sh` builds `build/Stay.dmg` for both Apple silicon and Intel, signs it with a Developer ID and has Apple notarise it. It reads the signing identity and notary key from the environment; see the top of the script.

## Licence

MIT. See [LICENSE](LICENSE).
