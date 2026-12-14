#!/usr/bin/env bash
# install.sh: set this setup up on a fresh fedora install.
#
#   ./install.sh            packages, fonts, cursor, links, login entry
#   ./install.sh --login    the same, and make sddm with the merc theme the login screen
#   ./install.sh --boot     the same, and put the wallpaper on the boot screen and boot menu
#   ./install.sh --no-dev   skip the programming tools (compilers, rust, neovim plugins)
#   ./install.sh --no-spotify  skip spotify and its theme
#   ./install.sh --fans     also fan control for this laptop (a patched driver, see fans/)
#
# safe to run again: every step checks what is already there. a config that
# is in the way is moved aside to <name>.before-merc first; the shared app
# settings `merc apps` changes are saved first and put back by
# `merc apps --restore`.
set -euo pipefail

root="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
login=0
boot=0
spotify=1
fans=0
dev=1
for arg in "$@"; do
    case "$arg" in
        --login) login=1 ;;
        --boot) boot=1 ;;
        --no-dev) dev=0 ;;
        --no-spotify) spotify=0 ;;
        --fans) fans=1 ;;
        -h | --help) sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $arg" >&2; exit 2 ;;
    esac
done

say() { printf '\n\033[1m== %s\033[0m\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

[ "$(id -u)" -ne 0 ] || { echo "run this as your own user, not as root; it asks for sudo when needed" >&2; exit 1; }
. /etc/os-release
[ "${ID:-}" = fedora ] || { echo "this script is written for fedora (found: ${ID:-unknown})" >&2; exit 1; }
have sudo || { echo "sudo is needed" >&2; exit 1; }

# ------------------------------------------------------------------ packages
say "package sources"
sudo dnf -y install dnf-plugins-core
# hyprland, hyprlock, hypridle and quickshell are not in fedora itself.
sudo dnf -y copr enable ashbuk/Hyprland-Fedora
sudo dnf -y copr enable errornointernet/quickshell

desktop=(
    hyprland hyprlock hypridle xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    quickshell qt6-qtwayland qt6-qtsvg
    foot fish swaybg cliphist udiskie cava grim slurp wl-clipboard
    brightnessctl playerctl jq
    pipewire pipewire-pulseaudio pipewire-utils wireplumber
    NetworkManager-wifi bluez upower polkit-kde
    btop fastfetch zathura zathura-pdf-mupdf firefox imv mpv
    eza zoxide bat ripgrep fd-find
    w3m                              # html in the terminal: `hv file.html`, <leader>hv in neovim
    jetbrains-mono-fonts fontconfig
    git curl unzip tar xz python3 flatpak
    plasma-workspace breeze-gtk      # `merc apps`: colours for qt/kde and gtk programs
    papirus-icon-theme               # `merc apps`: the folder icons are redrawn from it
    ImageMagick                      # the picture logo in fastfetch, boot pictures
)
devel=(
    neovim gcc gcc-c++ make cmake clang clang-tools-extra bear
    /usr/bin/node /usr/bin/npm tree-sitter-cli python3-pip rustup
)
pkgs=("${desktop[@]}")
[ "$dev" -eq 1 ] && pkgs+=("${devel[@]}")
[ "$login" -eq 1 ] && pkgs+=(sddm)
[ "$boot" -eq 1 ] && pkgs+=(plymouth plymouth-scripts plymouth-plugin-two-step grub2-tools grub2-tools-extra)

say "packages"
sudo dnf -y install "${pkgs[@]}"

# ------------------------------------------------- things fedora does not ship
fetch() { curl -fL --retry 3 --progress-bar -o "$2" "$1"; }
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fonts="$HOME/.local/share/fonts/JetBrainsMono"
if ! fc-list 2>/dev/null | grep -qi "JetBrainsMono Nerd Font"; then
    say "font: jetbrains mono nerd font"
    fetch https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz "$tmp/font.tar.xz"
    mkdir -p "$fonts"
    tar -xJf "$tmp/font.tar.xz" -C "$fonts"
    fc-cache -f
fi

icons="$HOME/.local/share/icons"
if [ ! -d "$icons/Bibata-Modern-Classic" ] && [ ! -d /usr/share/icons/Bibata-Modern-Classic ]; then
    say "cursor: bibata modern classic"
    fetch https://github.com/ful1e5/Bibata_Cursor/releases/latest/download/Bibata-Modern-Classic.tar.xz "$tmp/cursor.tar.xz"
    mkdir -p "$icons"
    tar -xJf "$tmp/cursor.tar.xz" -C "$icons"
fi

if ! have yazi && [ ! -x "$HOME/.local/bin/yazi" ]; then
    say "file manager: yazi"
    fetch "https://github.com/sxyazi/yazi/releases/latest/download/yazi-$(uname -m)-unknown-linux-gnu.zip" "$tmp/yazi.zip"
    unzip -q "$tmp/yazi.zip" -d "$tmp/yazi"
    mkdir -p "$HOME/.local/bin"
    install -m 755 "$tmp"/yazi/*/yazi "$tmp"/yazi/*/ya "$HOME/.local/bin/"
fi

if [ "$dev" -eq 1 ] && ! [ -x "$HOME/.cargo/bin/cargo" ]; then
    say "rust toolchain"
    rustup-init -y --no-modify-path -c rust-analyzer -c rust-src -c clippy -c rustfmt
fi
if [ "$dev" -eq 1 ] && [ -x "$HOME/.cargo/bin/rustup" ]; then
    "$HOME/.cargo/bin/rustup" component add rust-analyzer rust-src >/dev/null 2>&1 || true
fi

# spotify as a user flatpak: spicetify, which themes it, has to be able to
# write to spotify's own files, and a system-wide install is root's.
if [ "$spotify" -eq 1 ]; then
    say "spotify"
    flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    flatpak install --user -y --noninteractive flathub com.spotify.Client
    if [ ! -x "$HOME/.spicetify/spicetify" ]; then
        say "spicetify (themes spotify)"
        tag="$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/spicetify/cli/releases/latest)"
        tag="${tag##*/}"
        fetch "https://github.com/spicetify/cli/releases/download/$tag/spicetify-${tag#v}-linux-amd64.tar.gz" "$tmp/spicetify.tar.gz"
        mkdir -p "$HOME/.spicetify"
        tar -xzf "$tmp/spicetify.tar.gz" -C "$HOME/.spicetify"
        chmod +x "$HOME/.spicetify/spicetify"
    fi
fi

# -------------------------------------------------------------------- links
# put a link at $2 pointing to $1; whatever was there is kept as $2.before-merc
link() {
    local target="$1" at="$2"
    [ "$(readlink -f "$at" 2>/dev/null || true)" = "$(readlink -f "$target")" ] && return 0
    if [ -e "$at" ] || [ -L "$at" ]; then
        mv -T "$at" "$at.before-merc.$(date +%s)"
        echo "kept the existing $(basename "$at") as $at.before-merc.*"
    fi
    mkdir -p "$(dirname "$at")"
    ln -s "$target" "$at"
}

say "configs"
[ "$dev" -eq 1 ] && link "$root/nvim" "$HOME/.config/nvim"
mkdir -p "$HOME/.config/systemd/user" "$HOME/.local/state/merc"
install -m 644 "$root/session/hyprland-session.target" "$HOME/.config/systemd/user/"
systemctl --user daemon-reload 2>/dev/null || true

"$root/bin/merc" build

# -------------------------------------------------------------- login screen
say "login entry"
sudo install -D -m 644 "$root/session/merc.desktop" /usr/share/wayland-sessions/hyprland-merc.desktop

if [ "$login" -eq 1 ]; then
    say "login screen (sddm)"
    sudo install -d /usr/share/sddm/themes/merc /etc/sddm.conf.d
    sudo install -m 644 "$root/login/Main.qml" "$root/login/metadata.desktop" "$root/wallpaper/merc.png" /usr/share/sddm/themes/merc/
    printf '[Theme]\nCurrent=merc\n' | sudo tee /etc/sddm.conf.d/90-merc.conf >/dev/null
    sudo systemctl enable --force sddm.service
    sudo systemctl set-default graphical.target
fi

# --------------------------------------------------------------- boot screen
if [ "$boot" -eq 1 ]; then
    say "boot screen (plymouth)"
    "$root/bin/merc" boot >/dev/null
    sudo install -d /usr/share/plymouth/themes/merc
    sudo cp /usr/share/plymouth/themes/spinner/*.png /usr/share/plymouth/themes/merc/
    sudo rm -f /usr/share/plymouth/themes/merc/watermark.png
    sudo install -m 644 "$root/boot/merc.plymouth" "$root/boot/background-tile.png" /usr/share/plymouth/themes/merc/
    sudo plymouth-set-default-theme merc -R

    say "boot menu (grub)"
    "$root/bin/merc" grub >/dev/null
    sudo install -d /boot/grub2/themes/merc
    sudo install -m 644 "$root/boot/grub/theme.txt" "$root/boot/grub/background.png" "$root"/boot/grub/*.pf2 /boot/grub2/themes/merc/
    sudo cp -n /etc/default/grub /etc/default/grub.before-merc
    sudo sed -i -e '/^GRUB_THEME=/d' -e 's/^GRUB_TERMINAL_OUTPUT=.*/GRUB_TERMINAL_OUTPUT="gfxterm"/' /etc/default/grub
    echo 'GRUB_THEME="/boot/grub2/themes/merc/theme.txt"' | sudo tee -a /etc/default/grub >/dev/null
    sudo grub2-mkconfig -o /boot/grub2/grub.cfg
fi

# --------------------------------------------------------------- fan control
if [ "$fans" -eq 1 ]; then
    say "fan control (driver for the clevo firmware, rebuilt for each kernel)"
    sudo "$root/fans/install.sh"
fi

# ------------------------------------------------------------ neovim plugins
if [ "$dev" -eq 1 ]; then
    say "neovim plugins and language servers (a few minutes the first time)"
    MERC_ROOT="$root" nvim --headless "+Lazy! sync" +qa || true
    MERC_ROOT="$root" nvim --headless \
        -c 'lua require("lazy").load({ plugins = { "nvim-lspconfig" } })' \
        -c 'MasonToolsInstallSync' -c 'qa' || true
fi

# ------------------------------------------------------- the rest of the apps
# colours, folder icons, one cursor everywhere and which program opens which
# file; everything it changes is saved first (merc apps --restore undoes it).
say "apps: colours, icons, cursor, default programs"
"$root/bin/merc" apps || true
[ -d "$HOME/.var/app/dev.vencord.Vesktop" ] && { "$root/bin/merc" discord || true; }
# firefox and spotify make their settings on first start; theme them now if
# they already have, otherwise the closing notes say what to run.
"$root/bin/merc" startpage >/dev/null 2>&1 || true
[ "$spotify" -eq 1 ] && { "$root/bin/merc" spotify >/dev/null 2>&1 || true; }

say "check"
"$root/bin/merc" check || true

cat <<EOF

done. log out and pick "Hyprland (merc)" on the login screen.

  super + enter   terminal            super + a       launcher
  super + slash   every shortcut      super + l       lock

already done: colours, icons, cursor and default programs for every app
(undo with: $root/bin/merc apps --restore).

after starting each program once, run (each with --restore to undo):
  $root/bin/merc firefox    colours and interface style for firefox (needs the pywalfox extension)
  $root/bin/merc startpage  the wallpaper and a clock as firefox's start page
  $root/bin/merc spotify    theme for spotify (open and close spotify first)
  $root/bin/merc discord    theme for betterdiscord and vesktop

not handled here: the nvidia driver (rpmfusion: akmod-nvidia). without it the
setup runs on the built-in graphics and the hdmi port wired to the nvidia card
stays dark.
EOF
