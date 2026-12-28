# onix

Turns a fresh Arch install into my system: isolated Hyprland and Niri desktops,
packages, login screen, firewall, snapshots and a fallback kernel.

| Path | What it is |
|---|---|
| `install.sh` | The installer. Safe to re-run; `--dry-run` shows what it would do |
| `collect.sh` | Copies this machine's live configs back into `desktops/` |
| `audit.sh` | Checks that the two desktops share no state |
| `packages/` | `common`, `laptop`, `desktop`, `chaotic`; optional `dev`, `apps`, `gnome` |
| `desktops/` | Configs and scripts, installed to `~/.desktops` |
| `system/` | Session launcher and login entries |
| `archinstall/laptop.json` | Answers for the Arch installer (checked with 4.5) |
| `wallpapers/` | Not in git (242 MB). Copy it over separately |

## New laptop

Practise in a virtual machine first. Installing erases the disk you select.

1. Boot the Arch ISO, get online, copy `laptop.json` over, then run
   `archinstall --config laptop.json`.
2. In the menu, set what the file leaves out on purpose: the **disk** (Btrfs with
   subvolumes, **LUKS encryption on**, and a **/boot of at least 2 GB** if you
   will build kernels), your **user** (with sudo) and **passwords**.
   Leave its snapshot option off; `install.sh` sets up snapper.
3. Reboot, log in, copy this folder over, including `wallpapers/`, and run
   `./install.sh laptop` (add `--dev` for the tools below, `--apps` for browsers and editors).
4. Reboot and pick "Hyprland (isolated)" or "Niri (isolated)".

## Day to day

Edit the live configs in `~/.desktops`, then `./collect.sh`, `git diff`, commit.
On the other machine: `git pull && ./install.sh laptop --user-only`. Files it
replaces are kept in `~/.desktops/backup-<time>`.

## Development (`--dev`)

Adds QEMU and virt-manager, `virtme-ng`, `devtools`, `ccache`, debuggers, and
`distrobox` with podman. Log out and back in afterwards to manage VMs.

Test in this order, so a mistake costs as little as possible:

1. **Apps and libraries:** a container, e.g. `distrobox create -n test -i archlinux`.
2. **Boot, services, untrusted software:** a VM with a snapshot.
3. **Kernels:** boot a build in seconds, without installing it. In a kernel tree:
   `vng --build`, then `vng`.
4. **Drivers, power, suspend:** real hardware only.

To install a custom kernel, start from Arch's package: `pkgctl repo clone linux`,
rename `pkgbase` (say `linux-onix`), change the config or add patches, build with
`makepkg -s`, install with `pacman -U`, then rerun `grub-mkconfig`. Keep `linux`
and `linux-lts` installed so there is always a kernel that boots. Leave Secure
Boot off unless you sign your kernels.

## Known limits

- The full install has not been run on a fresh machine yet.
- Kernels live on `/boot`, outside the snapshots. After rolling back across a
  kernel update, reinstall `linux` and `linux-lts`.
- Snapshots are not yet bootable from GRUB.
- Docker is installed but not enabled.
