#!/bin/bash
# Turns a fresh Arch install into this system. Run as your normal user; it
# calls sudo itself. Safe to re-run: config files it would change are kept in
# ~/.desktops/backup-<time>.
#
#   ./install.sh laptop|desktop [--dev] [--apps] [--gnome] [--dry-run]
#   ./install.sh laptop|desktop --user-only     configs and themes, no root
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
base="${DESKTOPS:-$HOME/.desktops}"
SILENT_REV=8ba4a082409a65465b7221903e91cd4205cceb9c

usage() { sed -n '2,8s/^# \{0,1\}//p' "$0"; exit "${1:-2}"; }
profile="${1:-}"; case "$profile" in laptop|desktop) shift ;; -h|--help) usage 0 ;; *) usage ;; esac
lists=(common "$profile" chaotic); dry=0; user_only=0; dev=0
for a in "$@"; do case "$a" in
    --dev) lists+=(dev); dev=1 ;;
    --apps) lists+=(apps) ;; --gnome) lists+=(gnome) ;;
    --dry-run) dry=1 ;; --user-only) user_only=1 ;; *) usage ;;
esac; done
[ "$(id -u)" != 0 ] || { echo "Run as your normal user, not root." >&2; exit 1; }
command -v pacman >/dev/null || { echo "This needs Arch Linux." >&2; exit 1; }

say() { printf '\n==> %s\n' "$*"; }
run() { if [ $dry = 1 ]; then printf '   would run: %s\n' "$*"; else "$@"; fi; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

chaotic_repo() {
    grep -q '^\[chaotic-aur\]' /etc/pacman.conf && return
    say "Adding the chaotic-aur repository"
    local key=3056513887B78AEB url=https://cdn-mirror.chaotic.cx/chaotic-aur
    run sudo pacman-key --recv-key $key --keyserver keyserver.ubuntu.com
    run sudo pacman-key --lsign-key $key
    run sudo pacman -U --noconfirm "$url/chaotic-keyring.pkg.tar.zst" "$url/chaotic-mirrorlist.pkg.tar.zst"
    [ $dry = 1 ] || printf '\n[chaotic-aur]\nInclude = /etc/pacman.d/chaotic-mirrorlist\n' | sudo tee -a /etc/pacman.conf >/dev/null
}

packages() {
    say "Packages: ${lists[*]}"
    local pkgs; mapfile -t pkgs < <(for l in "${lists[@]}"; do sed 's/#.*//' "$here/packages/$l.txt"; done | awk 'NF {print $1}' | sort -u)
    run sudo pacman -Syu --needed "${pkgs[@]}"
}

login_screen() {
    say "Login screen and session entries"
    run sudo install -Dm755 "$here/system/isolated-session" /usr/local/bin/isolated-session
    for n in hyprland niri; do
        run sudo install -Dm644 "$here/system/$n-isolated.desktop" "/usr/local/share/wayland-sessions/$n-isolated.desktop"
    done
    # the desktops' wallpaper scripts write here; SDDM only reads it
    run sudo install -d -o "$USER" -g "$(id -gn)" -m755 /var/lib/sddm-wallpaper

    local dst=/usr/share/sddm/themes/silent src="$tmp/silent"
    [ ! -d $dst ] || { echo "   theme already installed"; return; }
    run git clone -q https://github.com/uiriansan/SilentSDDM "$src"
    run git -C "$src" checkout -q $SILENT_REV
    [ $dry = 0 ] || return 0
    sed -E 's/^(background = )"smoky.jpg"/\1"current.jpg"/' "$src/configs/default.conf" > "$src/configs/wallpaper.conf"
    sed -i 's#^ConfigFile=.*#ConfigFile=configs/wallpaper.conf#' "$src/metadata.desktop"
    ln -sfn /var/lib/sddm-wallpaper/current.jpg "$src/backgrounds/current.jpg"
    sudo install -d $dst /usr/share/fonts/silent-sddm /etc/sddm.conf.d
    (cd "$src" && sudo cp -r Main.qml qmldir metadata.desktop LICENSE components configs icons backgrounds $dst/)
    sudo cp -r "$src"/fonts/. /usr/share/fonts/silent-sddm/
    sudo chmod -R u=rwX,go=rX $dst /usr/share/fonts/silent-sddm
    printf '[General]\nInputMethod=qtvirtualkeyboard\nGreeterEnvironment=QML2_IMPORT_PATH=%s/components/,QT_IM_MODULE=qtvirtualkeyboard\n\n[Theme]\nCurrent=silent\n' $dst |
        sudo tee /etc/sddm.conf.d/silent.conf >/dev/null
    fc-cache -f
}

services() {
    say "Services, firewall and shell"
    local units=(NetworkManager.service bluetooth.service cups.socket sddm.service systemd-timesyncd.service ufw.service)
    [ $profile = desktop ] || units+=(power-profiles-daemon.service thermald.service)
    run sudo systemctl enable "${units[@]}"
    run sudo ufw default deny incoming
    run sudo ufw --force enable
    [ "$(getent passwd "$USER" | cut -d: -f7)" = /usr/bin/fish ] || run sudo usermod -s /usr/bin/fish "$USER"
}

dev_tools() {
    say "Virtual machines"
    run sudo systemctl enable --now libvirtd.socket
    run sudo usermod -aG libvirt "$USER"
    # ufw drops incoming and forwarded traffic, which would leave guests with no
    # address, DNS or internet. virbr0 is libvirt's own bridge, not the LAN.
    run sudo ufw allow in on virbr0 to any port 67 proto udp
    run sudo ufw allow in on virbr0 to any port 53
    run sudo ufw route allow in on virbr0
    run sudo virsh -c qemu:///system net-autostart default
}

recovery() {
    say "Snapshots and fallback kernel"
    if [ "$(findmnt -no FSTYPE /)" != btrfs ]; then
        echo "   / is not btrfs: skipping snapshots"
    elif [ -e /etc/snapper/configs/root ]; then
        echo "   snapper already configured"
    elif [ -e /.snapshots ]; then
        echo "   /.snapshots exists without a snapper config: set snapper up by hand"
    else
        run sudo snapper -c root create-config /
        run sudo snapper -c root set-config NUMBER_LIMIT=20 NUMBER_LIMIT_IMPORTANT=5 TIMELINE_CREATE=no
        run sudo systemctl enable snapper-cleanup.timer
    fi
    if [ -f /etc/default/grub ]; then
        # without this GRUB lists linux-lts first and boots it by default
        grep -q '^GRUB_TOP_LEVEL=' /etc/default/grub ||
            { [ $dry = 1 ] || echo 'GRUB_TOP_LEVEL="/boot/vmlinuz-linux"' | sudo tee -a /etc/default/grub >/dev/null; }
        run sudo grub-mkconfig -o /boot/grub/grub.cfg
    fi
}

# copy a tree of configs, filling in paths and backing up what it replaces
backup="$base/backup-$(date +%Y%m%d-%H%M%S)"
place() {
    local src="$1" f rel out
    while IFS= read -r -d '' f; do
        rel="${f#"$src"/}"; out="$tmp/file"
        cp "$f" "$out"
        if grep -qIF '@DESKTOPS@' "$out"; then sed -i "s#@DESKTOPS@#$base#g" "$out"; fi
        cmp -s "$out" "$base/$rel" && continue
        [ $dry = 0 ] || { echo "   would write: $base/$rel"; continue; }
        if [ -e "$base/$rel" ]; then
            mkdir -p "$backup/$(dirname "$rel")"; cp -p "$base/$rel" "$backup/$rel"
        fi
        mkdir -p "$base/$(dirname "$rel")"
        install -m "$(stat -c %a "$f")" "$out" "$base/$rel"
    done < <(find "$src" -type f -print0)
}

configs() {
    say "Desktop configs into $base"
    [ $dry = 1 ] || mkdir -p "$base"/{hyprland,niri}/{bin,config,cache,state,data/themes,data/icons,wallpapers}
    place "$here/desktops"
    [ ! -d "$backup" ] || echo "   replaced files saved in $backup"
}

themes() {
    say "Themes and wallpapers"
    [ $dry = 0 ] || { echo "   would fetch Orchis and Flatery, and copy wallpapers/"; return; }
    local h="$base/hyprland" n="$base/niri" r
    if [ ! -d "$h/data/themes/Orchis-Red-Dark-Dracula" ] || [ ! -d "$n/data/themes/Orchis-Red-Dark-Dracula" ]; then
        git clone -q --depth 1 https://github.com/vinceliuice/Orchis-theme "$tmp/orchis"
        mkdir "$tmp/out"
        # its installer also writes to the user's config, so give it a scratch home
        (cd "$tmp/orchis" && HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" ./install.sh -d "$tmp/out" -t red grey -c dark --tweaks dracula >/dev/null)
        for r in "$h" "$n"; do cp -r "$tmp/out/." "$r/data/themes/"; done
    fi
    if [ ! -d "$h/data/icons/Flatery" ]; then
        git clone -q --depth 1 https://github.com/cbrnix/Flatery "$tmp/flatery"
        cp -r "$tmp/flatery/Flatery" "$tmp/flatery/Flatery-Dark" "$h/data/icons/"
    fi
    if [ -d "$here/wallpapers" ]; then
        for r in "$h" "$n"; do cp -r --reflink=auto --update=none "$here/wallpapers/." "$r/wallpapers/"; done
    fi
    [ -n "$(find "$h/wallpapers" -type f -print -quit)" ] ||
        echo "   NOTE: no wallpapers. Add images to $h/wallpapers and $n/wallpapers, or the colours have nothing to work from."
}

if [ $user_only = 0 ]; then
    chaotic_repo; packages; login_screen; services
    [ $dev = 0 ] || dev_tools
    recovery
fi
configs
themes
[ $dry = 1 ] || DESKTOPS="$base" "$here/audit.sh" || echo "audit.sh found shared paths, see above"
say "Done. Reboot, then pick 'Hyprland (isolated)' or 'Niri (isolated)' at the login screen."
