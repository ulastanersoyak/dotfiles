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
- `foot/`, `fish/`, `lock/`: terminal, shell prompt, colours and helpers, lock screen
- `nvim/`: the whole neovim config; `~/.config/nvim` is a link to it
- `login/`: sddm login screen that matches the lock screen
- `boot/`: boot screen (plymouth) with the wallpaper behind a small spinner, and a boot menu (grub) theme
- `apps/`: zathura, btop, fastfetch, yazi, imv, mpv, discord and spotify themes
- `firefox/`, `share/`: pywalfox colours, kde colour scheme
- `wallpaper/merc.png`: the wallpaper the palette comes from
- `install.sh`: sets all of it up on a fresh fedora install

## install

on a fresh fedora install:

```sh
sudo dnf install -y git
git clone git@github.com:ulastanersoyak/dotfiles.git ~/merc
~/merc/install.sh            # add --login for the themed sddm login screen, --boot for the boot screen and boot menu, --fans for fan control
```

it enables the two copr repositories hyprland and quickshell come from,
installs the packages, the nerd font, the cursor theme and yazi, links
`~/.config/nvim` to `nvim/`, installs neovim's plugins and language servers,
and adds the login entry. it can be run again, and a config that is in the
way is moved aside to `<name>.before-merc` and never overwritten.
`--no-dev` leaves out the compilers, rust and the neovim part. the nvidia
driver is not installed by it.

by hand, or to try it without installing anything:

```sh
bin/merc build      # render the templates
bin/merc test       # try it in a window inside the current session (alt instead of super)
bin/merc session    # prints the command that adds it to the login screen
bin/merc login      # prints the commands that theme the login screen itself (sddm)
bin/merc boot       # prints the commands that put the wallpaper on the boot screen
bin/merc grub       # prints the commands that theme the boot menu
bin/merc startpage  # the wallpaper and a clock as firefox's start page (--restore to undo)
```

then pick `Hyprland (merc)` at the login screen.

colours for programs outside this folder are applied on request, and each one
can be undone:

```sh
bin/merc firefox    # pywalfox            (--restore)
bin/merc apps       # qt/kde and gtk apps, folder icons, one cursor everywhere, default apps (--restore)
bin/merc discord    # betterdiscord and vesktop theme (--restore)
bin/merc spotify    # spotify theme through spicetify (--restore)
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

## neovim

lazy.nvim config with language servers, formatting on save and treesitter
for c, c++, rust, python, bash, cmake, make and bitbake, plus lua for the
config itself.

| keys | does |
| --- | --- |
| space m m | build the project (cargo, cmake or make), errors in the quickfix list |
| ]q / [q | next / previous error |
| gd / grr / grn / gra | definition / references / rename / code action |
| space f | format |
| space s f / space s g | find files / grep |
| - | file manager (oil) |
| space g d / g s / g m | git diff side by side: all changes / staged / this branch (space g q closes) |
| space g h / g l | history of this file / of the repo |
| space h d / ]h [h | this file against git / next and previous change |
| space h v / space h w | html file rendered beside it (redraws on save) / browsed in w3m |

cmake projects get `build/compile_commands.json` on the first build, which
is what clangd reads; `:CompileDb` records one for plain makefile projects.

## bar

workspaces and window title on the left; previous / play / next, a sound wave
and the track in the middle; notifications, screens, keyboard layout, cpu,
gpu, fans, disk, network traffic, bluetooth, volume, battery and clock on the right.
most items open a panel when clicked.

## hardware

this is written for one laptop: intel graphics driving the built-in screen
(`eDP-1`) and an nvidia card wired to the hdmi port (`HDMI-A-3`). the nvidia
card stays asleep unless the gpu panel says otherwise and the laptop is on
power. on other hardware, `hypr/lua/monitors.lua` and `hypr/lua/env.lua` are
the files to change.

### fans

the laptop is a monster tulpar t6, a clevo board. its firmware drives the
fans, and tuxedo's driver for clevo laptops can set them, but it refuses to
load on anything that isn't a tuxedo laptop. `fans/monster.patch` adds
monster to the list it accepts and changes nothing else.

```
sudo fans/install.sh            # build it with dkms (rebuilt for each kernel) and load it
sudo fans/install.sh --remove   # take it out again
```

after that the fans panel on the bar switches between automatic and a fixed
speed (`bin/merc-fan` does the work). on a fixed speed the firmware takes the
fans back above 92°c (processor) or 87°c (graphics card), and after suspend
or a restart.

## credits

- the discord theme in `apps/discord/pywal-discord` is
  [pywal-discord](https://github.com/franekxtb/pywal-discord), gpl-3.0
- the previous setup, built on panacea, is on the `master` branch
