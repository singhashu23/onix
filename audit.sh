#!/bin/bash
# Fails if either desktop still refers to shared or to the other desktop's state.
base="${DESKTOPS:-$HOME/.desktops}"; bad=0
check() { # label, pattern, paths...
    local l="$1" p="$2"; shift 2
    out=$(grep -rnIE "$p" "$@" --include='*' 2>/dev/null | grep -vE ':[0-9]+:\s*(//|#|--|\*)' | cut -c1-220)
    if [ -n "$out" ]; then echo "LEAK ($l):"; echo "$out"; bad=1; else echo "ok: $l"; fi
}
for n in hyprland niri; do
    r="$base/$n"; other=niri; [ $n = niri ] && other=hyprland
    active=("$r/bin" "$r/config/quickshell"); [ $n = niri ] && active+=("$r/config/niri") || active+=("$r/config/hypr/hyprland.lua" "$r/config/wlogout" "$r/config/kitty")
    check "$n: shared home paths" '(~|\$HOME|"HOME"\)|HOME,|/home/[a-z0-9_-]+)[^ ]*[ +."]*/?\.(cache|config|local|themes)\b' "${active[@]}"
    check "$n: refers to $other's root" "\.desktops/$other" "$r/bin" "$r/config"
    l=$(find "$r" -type l -lname '/*' | while read -r x; do t=$(readlink "$x"); case "$t" in "$r"/*) ;; *) echo "$x -> $t";; esac; done | head)
    [ -z "$l" ] && echo "ok: $n: no symlinks leaving its root" || { echo "LEAK symlinks:"; echo "$l"; bad=1; }
done
dup=$(find "$base/hyprland" "$base/niri" -type f -links +1 | head -3)
[ -z "$dup" ] && echo "ok: no hard-linked files" || { echo "LEAK hardlinks: $dup"; bad=1; }
exit $bad
