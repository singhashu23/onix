if status is-interactive
    # Starship prompt (skipped if starship isn't installed)
    if type -q starship
        starship init fish | source
    end

    # Per-project language versions (skipped if mise isn't installed)
    if type -q mise
        mise activate fish | source
    end

    # Fuzzy finder keys: Ctrl+R history, Ctrl+T files, Alt+C change directory
    if type -q fzf
        fzf --fish | source
    end

    # Smarter cd: z <part of a path>, zi to pick from a list
    if type -q zoxide
        zoxide init fish | source
    end
end
