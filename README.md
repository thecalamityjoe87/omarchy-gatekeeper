# Gatekeeper

Matching boot, loading, login and lock screens for [Omarchy](https://omarchy.org/)
that follow your theme.

![The lock screen with the password field up](preview.png)

## What it changes

| Screen | What you see |
| --- | --- |
| **Boot** | Omarchy's square logo over the password field that unlocks your drive |
| **Loading** | The same logo, filling with color as your desktop loads |
| **Login** | Your wallpaper, a corner clock, and your picture and password field when you type |
| **Lock** | The login screen, plus the weather and what's playing |

![Boot, loading, and the lock screen at rest and after a wrong password](screens.png)

- Colors and font come from your theme, built in or installed, light or dark, and
  from its `[lock]` section where it has one
- Show the password with the eye or <kbd>Tab</kbd>, or while holding <kbd>Alt</kbd>+<kbd>F8</kbd>
- Switch keyboard layouts with <kbd>Shift</kbd>+<kbd>Tab</kbd> at the boot and login screens
- Fingerprint unlock at the lock screen, where Omarchy has it set up

## Requirements

- A current Omarchy (made for 4.6.1), with Hyprland and the Quickshell-based `omarchy-shell`
- For the boot screen, Omarchy's own boot splash. Apple Silicon Macs use a different
  one, so there the boot screen is left alone

## Install

```bash
omarchy plugin add https://github.com/thecalamityjoe87/omarchy-gatekeeper.git --enable
```

That gives you the lock screen. The other three run before your desktop does, where
no plugin can, so they have an installer of their own:

```bash
~/.config/omarchy/plugins/thecalamityjoe87.gatekeeper/install
```

It asks for your password, takes a system snapshot, and rebuilds your boot image. Add
`--no-boot` to leave the boot screen and the boot image alone. Restart to see it all.

Run it again after `omarchy plugin update`, to bring the other three up to date.

## Uninstall

```bash
~/.config/omarchy/plugins/thecalamityjoe87.gatekeeper/uninstall
omarchy plugin remove thecalamityjoe87.gatekeeper
```

In that order: the first puts Omarchy's own screens back and rebuilds the boot image.

## If something goes wrong

Each screen hands over to Omarchy's own if it can't start, and Omarchy's code is what
takes and checks your password at the boot screen. If your computer still won't start,
hold <kbd>Space</kbd> as it does and pick the snapshot the installer took.

When an Omarchy update changes its boot splash, your boot image gets Omarchy's screen
until Gatekeeper has caught up.

## Options

On the plugin's entry in `~/.config/omarchy/shell.json`:

```json
{ "id": "thecalamityjoe87.gatekeeper", "weather": false, "keepScreenOnAC": false }
```

| Option | Default | |
| --- | --- | --- |
| `weather` | `true` | Show the weather on the lock screen |
| `keepScreenOnAC` | `true` | Leave the screen on while locked and plugged in |

## Good to know

- **Weather:** it uses the place you set for Omarchy's weather. With none set, it finds
  your city through `geo.omarchy.org`, as Omarchy's own widget does, and asks
  `api.open-meteo.com` for the forecast.
- **Login screen files:** your wallpaper and picture are copied to
  `/var/lib/omarchy-gatekeeper`, since the login screen can't read your home folder.
  Other users of the computer can read that folder.
- **Font and scale at boot:** these are set when the boot image is built. After changing
  either, run `sudo omarchy-boot-rebuild`. Colors follow your theme without it.
- **Secure Boot:** works with it on, tested on one HP laptop. Omarchy then can't hand the boot screen a new theme's colors,
  so it keeps those the boot image was built with. Run `sudo omarchy-boot-rebuild` after
  changing theme to update them.
- **Tokyo Night:** the boot screen takes the theme's blue, like the other screens, not
  the green Omarchy gives it there.
- **Language and clock:** the boot and login screens are in English, and the clock is
  24-hour.

## Development

`./preview` opens the login screen in a window, where the password is `test`.
`shared/` holds what more than one screen draws: `SignInScreen.qml` for login and lock,
`BootView.qml` for boot and loading. `boot/known` lists the versions of Omarchy's boot
splash that `boot/Splash.qml` is written for.

## Credits

- The lock screen began as Ivan Correa's
  [ChromeOS Style Lock Screen](https://github.com/ivancorrea/omarchy-chromeos-lock), which also gave the login screen its layout
- The boot, loading and login screens build on Omarchy's own

MIT, see [LICENSE](LICENSE).
