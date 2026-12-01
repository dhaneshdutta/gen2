# gen2

my gentoo + hyprland + dshell + vfio win11 vm setup (lenovo loq, i7-13650hx + rtx 4060).

copy the `system/` (`/etc` and portage) stuff at your own risk, especially `fstab` and grub entries since uuids and pci ids are hardware specific.

## what's in here

- `system/portage/` - `make.conf`, `world`, `package.*`, `repos.conf`
- `system/etc/` - `fstab`, grub + vfio boot entries, `modprobe.d`, `udev`, `sysctl.d`, `conf.d`, openrc service list
- `home/` - hyprland lua config, `dshell`, quickshell, gtk/qt themes, shell configs, win11 vm xmls/scripts, and custom scripts

## usage

clone and restore:

```bash
git clone https://github.com/dhaneshdutta/gen2 ~/dev/git/gen2
cd ~/dev/git/gen2
./bootstrap.sh
```

to sync live changes from your system back into the repo:

```bash
./sync.sh
```

put any private keys in `~/.config/secrets.env` (see `home/config/shell/secrets.env.example`).
