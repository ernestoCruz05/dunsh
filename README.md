# dunsh

A Dunst 'shell': a set of [mplug](https://github.com/ernestoCruz05/mplug) plugins that
turn Dunst notifications into a lightweight desktop shell for MangoWM. Shell is a bit of a stretch but it's getting there :P
Volume and brightness OSDs, a now playing dashboard, a system tray, screenshots, a power menu and more, all rendered as Dunst popups and triggered from your keybinds.

Everything is on demand: nothing sits on screen until you trigger it (or, for a few plugins, until something happens), so there is no always on bar eating resources.

## Requirements

- MangoWM and the `mplug` daemon.
- `dunst` (`dunstify`, `dunstctl`) for all plugins.
- Per plugin tools:
  - `wpctl` (PipeWire): volume-controller, audio-switcher
  - `pactl` and `jq`: app-volume
  - `playerctl`: media-dashboard
  - `python3` with Pillow: media-dashboard album art
  - `brightnessctl`: brightness-controller
  - `grim`, `slurp`, `wl-clipboard`: screenshot
  - `loginctl` / `systemctl`: power-menu
  - coreutils `date`, `cal`: clock-calendar

## Install

```sh
mplug add https://github.com/ernestoCruz05/dunsh
mplug enable dunsh
```

Then restart the mplug daemon (plugins load at startup).

## Configuration

The system tray needs Dunst to forward clicks to notification actions. In
`~/.config/dunst/dunstrc` under `[global]`:

```ini
mouse_left_click = do_action
```

Optional, for small tray icons (the tray tags its notifications by appname):

```ini
[systray]
    appname = "Systray"
    min_icon_size = 24
    max_icon_size = 24
    history_ignore = yes

[systray_menu]
    appname = "SystrayMenu"
    history_ignore = yes
```

## Plugins

| Plugin | What it does | Trigger(s) |
|---|---|---|
| `systray` | On demand StatusNotifier tray as Dunst notifications, with click through app menus | `systray` (toggle) |
| `volume-controller` | System volume OSD with a progress bar and an animated icon | `volume_up`, `volume_down`, `volume_mute` |
| `app-volume` | Per app volume for the focused window (matches the app to its PipeWire stream) | `app_vol_up`, `app_vol_down`, `app_vol_mute` |
| `brightness-controller` | Screen brightness OSD | `brightness_up`, `brightness_down` |
| `media-dashboard` | Now playing dashboard with album art and playback controls | `media_dashboard`, `media_playpause`, `media_next`, `media_prev` |
| `audio-switcher` | Cycle the default audio output | `audio_switcher` |
| `clock-calendar` | Clock and calendar popups | `clock`, `calendar` |
| `system-metrics` | Battery and network status popups | `battery`, `network` |
| `screenshot` | Region screenshot to clipboard, with capture feedback | `screenshot` |
| `power-menu` | Lock / logout / suspend / reboot / power off | `power_menu` |
| `workspace-listener` | Passive: shows a popup when the active workspace changes | (no trigger) |

Trigger any of these with `mplug trigger <name>`.

## Example keybinds

For MangoWM (`~/.config/mango/keys.conf`):

```ini
bind=SUPER,m,spawn_shell,mplug trigger media_dashboard
bind=SUPER,s,spawn_shell,mplug trigger screenshot
bind=SUPER,p,spawn_shell,mplug trigger power_menu
bind=SUPER,t,spawn_shell,mplug trigger systray

# system volume
bind=NONE,XF86AudioRaiseVolume,spawn_shell,mplug trigger volume_up
bind=NONE,XF86AudioLowerVolume,spawn_shell,mplug trigger volume_down
bind=NONE,XF86AudioMute,spawn_shell,mplug trigger volume_mute

# per app volume for the focused window (SUPER+ALT scroll)
axisbind=SUPER+ALT,UP,spawn_shell,mplug trigger app_vol_up
axisbind=SUPER+ALT,DOWN,spawn_shell,mplug trigger app_vol_down
bind=SUPER+ALT,m,spawn_shell,mplug trigger app_vol_mute

# brightness
bind=NONE,XF86MonBrightnessUp,spawn_shell,mplug trigger brightness_up
bind=NONE,XF86MonBrightnessDown,spawn_shell,mplug trigger brightness_down
```

## Demos

Short clips for each plugin.

### systray


https://github.com/user-attachments/assets/ec02d80f-593e-44b2-9ac1-936876821959


### volume-controller


https://github.com/user-attachments/assets/2bdcc197-b221-4efc-b979-4f30271febd3


### app-volume
Don't use Opera or Opera GX


https://github.com/user-attachments/assets/9995aa00-ee34-4688-8ed9-4bea029ba0a3


### brightness-controller
Don't have I2C char on my kernel :P
Behaves the same way app-volume does
### media-dashboard
D


https://github.com/user-attachments/assets/bdc6290d-6631-41ec-a943-e355d35b3e94


### audio-switcher


https://github.com/user-attachments/assets/d5914734-c284-4afb-80fd-b400ad6f76ab


### clock-calendar
1st trigger shows the clock, second trigger shows the calendar


https://github.com/user-attachments/assets/d276241f-ff2d-4d89-ad4b-91f0d83fcd56


### system-metrics
This one is more laptop focused, so the updated version is on my laptop which i can't access rn :P
### screenshot
This one has the ugliest sprite of them all, but i was to tired at the time to fix it :<


https://github.com/user-attachments/assets/9125ef5b-707e-4d39-a39a-95ff897ff42d


### power-menu
Left click to trigger one of the logout options, you might need to change the .lua to call for the right tool


https://github.com/user-attachments/assets/900aff26-e44a-4906-a395-cba839f41161


### workspace-listener


https://github.com/user-attachments/assets/712d4707-c834-4da6-a4de-fc234025fdf0


