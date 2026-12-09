#!/usr/bin/env bash
# fans/install.sh: fan control for this laptop. run with sudo.
#
#   sudo fans/install.sh           build and install the driver, load it
#   sudo fans/install.sh --remove  take it all out again
#
# The fans are driven by the laptop's Clevo firmware. TUXEDO's driver
# (tuxedo-drivers, GPL-2) can talk to it, but refuses to load on anything but
# TUXEDO laptops with a 13th-gen or newer processor. monster.patch adds
# MONSTER to the list it accepts; nothing else in the driver is changed.
# DKMS rebuilds it for every new kernel. Only the modules needed for the fans
# are installed: tuxedo_compatibility_check, tuxedo_keyboard, clevo_acpi,
# clevo_wmi and tuxedo_io.
set -euo pipefail

version=4.25.2
sha256=a3cccf7f9c40fe212084096e663d5318d0f5dbdd598245432b0b16845ebd2d85
name=tuxedo-drivers-merc
here="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
src="/usr/src/$name-$version"
rules=/etc/udev/rules.d/99-merc-fans.rules
load=/etc/modules-load.d/merc-fans.conf

[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }

remove() {
    modprobe -r tuxedo_io clevo_acpi clevo_wmi tuxedo_keyboard 2>/dev/null || true
    dkms remove "$name/$version" --all 2>/dev/null || true
    rm -rf "$src" "$rules" "$load"
    udevadm control --reload
    echo "removed; the firmware runs the fans on its own as before"
}

if [ "${1:-}" = "--remove" ]; then remove; exit 0; fi

rpm -q dkms "kernel-devel-$(uname -r)" >/dev/null 2>&1 || dnf -y install dkms "kernel-devel-$(uname -r)" gcc make

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fsSL -o "$tmp/src.tgz" \
    "https://gitlab.com/tuxedocomputers/development/packages/tuxedo-drivers/-/archive/v$version/tuxedo-drivers-v$version.tar.gz"
echo "$sha256  $tmp/src.tgz" | sha256sum -c --quiet
tar -xzf "$tmp/src.tgz" -C "$tmp"
patch -d "$tmp/tuxedo-drivers-v$version" -p1 < "$here/monster.patch"

dkms remove "$name/$version" --all 2>/dev/null || true
rm -rf "$src"
cp -r "$tmp/tuxedo-drivers-v$version" "$src"
cat > "$src/dkms.conf" <<CONF
PACKAGE_NAME="$name"
PACKAGE_VERSION="$version"
MAKE[0]="make -C \${kernel_source_dir} M=\${dkms_tree}/\${PACKAGE_NAME}/\${PACKAGE_VERSION}/build/src modules"
CLEAN="make -C \${kernel_source_dir} M=\${dkms_tree}/\${PACKAGE_NAME}/\${PACKAGE_VERSION}/build/src clean"
BUILT_MODULE_NAME[0]="tuxedo_compatibility_check"
BUILT_MODULE_LOCATION[0]="src/tuxedo_compatibility_check/"
DEST_MODULE_LOCATION[0]="/extra"
BUILT_MODULE_NAME[1]="tuxedo_keyboard"
BUILT_MODULE_LOCATION[1]="src/"
DEST_MODULE_LOCATION[1]="/extra"
BUILT_MODULE_NAME[2]="clevo_acpi"
BUILT_MODULE_LOCATION[2]="src/"
DEST_MODULE_LOCATION[2]="/extra"
BUILT_MODULE_NAME[3]="clevo_wmi"
BUILT_MODULE_LOCATION[3]="src/"
DEST_MODULE_LOCATION[3]="/extra"
BUILT_MODULE_NAME[4]="tuxedo_io"
BUILT_MODULE_LOCATION[4]="src/tuxedo_io/"
DEST_MODULE_LOCATION[4]="/extra"
AUTOINSTALL="yes"
CONF
dkms install "$name/$version"

# the bar runs as you, not root: let the wheel group (admins) use the device
echo 'KERNEL=="tuxedo_io", GROUP="wheel", MODE="0660"' > "$rules"
printf 'clevo_acpi\ntuxedo_io\n' > "$load"
udevadm control --reload
modprobe clevo_acpi
modprobe tuxedo_io
udevadm trigger --subsystem-match=tuxedo_io 2>/dev/null || true
sleep 1
ls -l /dev/tuxedo_io
echo "installed. undo with: sudo $here/install.sh --remove"
