# merc

my fedora + hyprland setup. a window manager, a text-only bar, and one palette
taken from the wallpaper that colours everything else.

![the desktop: fastfetch, the file manager and neovim under the bar](screenshot.png)

it lives in its own folder and runs as its own login session, so it does not
touch `~/.config/hypr` or any other setup already on the machine.

## what's here

- `palette.toml`: every colour, in one place
- `bin/merc`: renders the `*.in` templates from the palette, and the commands below
- `hypr/`: hyprland config (lua): keys, monitors, window rules, gpu choice
- `shell/`: the bar, panels, launcher, window overview and notifications ([quickshell](https://quickshell.org))
- `foot/`, `fish/`, `nvim/`, `lock/`: terminal, shell colours, neovim colourscheme, lock screen
- `login/`: sddm login screen that matches the lock screen
- `apps/`: zathura, btop, fastfetch, yazi and discord themes
- `firefox/`, `share/`: pywalfox colours, kde colour scheme
- `wallpaper/merc.png`: the wallpaper the palette comes from

## needs

hyprland 0.57+, quickshell, foot, fish, hyprlock, hypridle, a nerd font,
`playerctl`, `cava`, `grim`, `slurp`, `wl-clipboard`, `brightnessctl`, `jq`,
networkmanager, pipewire. optional: yazi, zathura, btop, fastfetch, pywalfox,
betterdiscord.

## usage

```sh
git clone git@github.com:ulastanersoyak/dotfiles.git ~/merc
cd ~/merc
bin/merc build      # render the templates
bin/merc test       # try it in a window inside the current session (alt instead of super)
bin/merc session    # prints the command that adds it to the login screen
bin/merc login      # prints the commands that theme the login screen itself (sddm)
```

then pick `Hyprland (merc)` at the login screen.

colours for programs outside this folder are applied on request, and each one
can be undone:

```sh
bin/merc firefox    # pywalfox            (--restore)
bin/merc apps       # qt/kde and gtk apps (--restore)
bin/merc discord    # betterdiscord theme (--restore)
```

to change a colour, edit `palette.toml` and run `bin/merc build`.

## keys

| keys | does |
| --- | --- |
| super + enter | terminal |
| super + a | launcher |
| super + shift + q | close window |
| super + shift + tab | overview of all windows |
| super + e / f | file manager / firefox |
| super + m / z | media controls / sound |
| super + p | screens and projectors |
| super + shift + w / b / g | wi-fi / bluetooth / graphics card |
| super + n | notifications |
| super + l | lock |
| super + slash | the full list |

## bar

workspaces and window title on the left; previous / play / next, a sound wave
and the track in the middle; notifications, screens, keyboard layout, cpu,
gpu, disk, network traffic, bluetooth, volume, battery and clock on the right.
most items open a panel when clicked.

## hardware

this is written for one laptop: intel graphics driving the built-in screen
(`eDP-1`) and an nvidia card wired to the hdmi port (`HDMI-A-3`). the nvidia
card stays asleep unless the gpu panel says otherwise and the laptop is on
power. on other hardware, `hypr/lua/monitors.lua` and `hypr/lua/env.lua` are
the files to change.

## credits

- the discord theme in `apps/discord/pywal-discord` is
  [pywal-discord](https://github.com/franekxtb/pywal-discord), gpl-3.0
- the previous setup, built on panacea, is on the `master` branch
