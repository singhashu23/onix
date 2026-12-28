# Personal tools go last, so they can never shadow a system command or one
# desktop's own scripts. Inside an isolated desktop its bin/ always goes first.
fish_add_path --path --append --move $HOME/.local/bin
if set -q DESKTOP_ROOT
    fish_add_path --path --prepend --move $DESKTOP_ROOT/bin
end
