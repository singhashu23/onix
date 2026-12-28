# onix

Turns a fresh Arch install into my system: isolated Hyprland and Niri desktops,
packages, login screen, firewall, snapshots and a fallback kernel.

| Path | What it is |
|---|---|
| `install.sh` | The installer. Safe to re-run; `--dry-run` shows what it would do |
| `collect.sh` | Copies this machine's live configs back into `desktops/` |
| `audit.sh` | Checks that the two desktops share no state |
| `packages/` | `common`, `laptop`, `desktop`, `chaotic`; optional `apps`, `gnome` |
| `desktops/` | Configs and scripts, installed to `~/.desktops` |
| `system/` | Session launcher and login entries |
| `archinstall/laptop.json` | Answers for the Arch installer (checked with 4.5) |
| `wallpapers/` | Not in git (242 MB). Copy it over separately |

## New laptop

Practise in a virtual machine first. Installing erases the disk you select.

1. Boot the Arch ISO, get online, copy `laptop.json` over, then run
   `archinstall --config laptop.json`.
2. In the menu, set what the file leaves out on purpose: the **disk** (Btrfs with
   subvolumes, **LUKS encryption on**), your **user** (with sudo) and **passwords**.
   Leave its snapshot option off; `install.sh` sets up snapper.
3. Reboot, log in, copy this folder over, including `wallpapers/`, and run
   `./install.sh laptop` (add `--apps` for browsers and editors).
4. Reboot and pick "Hyprland (isolated)" or "Niri (isolated)".

## Day to day

Edit the live configs in `~/.desktops`, then `./collect.sh`, `git diff`, commit.
On the other machine: `git pull && ./install.sh laptop --user-only`. Files it
replaces are kept in `~/.desktops/backup-<time>`.

## Known limits

- Kernels live on `/boot`, outside the snapshots. After rolling back across a
  kernel update, reinstall `linux` and `linux-lts`.
- Snapshots are not yet bootable from GRUB.
- Docker is installed but not enabled.
