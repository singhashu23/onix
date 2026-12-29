# onvim

A small Neovim setup in the style of [NvChad](https://nvchad.com), aimed at
learning and writing Rust. It is a plain config, not a framework: every setting
is in this repo.

## Install

Needs Neovim 0.13 (the only version tested) and a [Nerd Font](https://www.nerdfonts.com).
On Arch:

    sudo pacman -S --needed neovim git gcc ripgrep fd wl-clipboard lazygit \
        rust rust-analyzer rust-src tree-sitter-cli

Move any existing config out of the way, then:

    git clone https://gitlab.com/oshashut/onvim "${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
    nvim

Plugins install themselves on first start.

## Keys

Press Space and wait to see a menu. `Space c h` searches every key.

| Key | Does |
|---|---|
| `Space f f` / `Space f w` | Find a file / find text |
| `Ctrl+n` | File tree |
| `Tab` / `Space x` | Next file / close file |
| `Alt+i` / `Alt+h` / `Alt+v` | Terminal: floating / below / right |
| `K` / `gd` | Show docs / go to definition |
| `Space d` / `Space c a` | Show the full error / suggested fixes |
| `Space r r` / `Space r t` / `Space r c` | Cargo run / test / clippy |
| `Space g g` | lazygit |
| `Ctrl+s` | Save (Rust files are formatted too) |

## Files

| Path | What it is |
|---|---|
| `init.lua` | Starts everything |
| `lua/options.lua` | Editor settings |
| `lua/mappings.lua` | Keys |
| `lua/lsp.lua` | Language server, errors, format on save |
| `lua/plugins/` | Plugins: looks, editing, code |
| `lazy-lock.json` | Exact plugin versions |
