#!/bin/bash
# Copies this machine's live desktop configs into the repo. Review `git diff`
# afterwards. Only what is listed here is ever copied: browser profiles, gh
# logins and the like live in the same folders and must stay out of git.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
live="${DESKTOPS:-$HOME/.desktops}"

hyprland=(bin config/fish config/foot config/fuzzel config/ghostty
          config/hypr/hyprland.lua config/kitty config/nvim config/qt6ct/qt6ct.conf
          config/quickshell config/user-dirs.dirs config/wal config/wlogout config/wofi)
niri=(bin config/fish config/niri config/qt6ct/qt6ct.conf config/quickshell
      config/user-dirs.dirs)

new=$(mktemp -d); trap 'rm -rf "$new"' EXIT
for d in hyprland niri; do
    declare -n paths=$d
    for p in "${paths[@]}"; do
        mkdir -p "$new/$d/$(dirname "$p")"
        cp -r "$live/$d/$p" "$new/$d/$p"
    done
done
find "$new" \( -name '.git' -o -name '*.bak*' -o -name '__pycache__' -o -name 'fish_variables' \) -prune -exec rm -rf {} +

# absolute paths become a placeholder that install.sh fills in again
grep -rlIF "$live" "$new" | while read -r f; do sed -i "s#$live#@DESKTOPS@#g" "$f"; done

if hits=$(grep -rnIE "gh[pousr]_[A-Za-z0-9]{20}|github_pat_|sk-[A-Za-z0-9_-]{20}|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY" "$new" | cut -d: -f1,2); then
    echo "Possible secrets, nothing copied:" >&2; echo "$hits" >&2; exit 1
fi
rm -rf "$here/desktops"; cp -r "$new" "$here/desktops"; chmod 755 "$here/desktops"
echo "Collected into $here/desktops. Check: git -C $here diff"
