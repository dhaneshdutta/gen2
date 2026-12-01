# gen2

Reproducible Gentoo Linux + Hyprland workstation configuration for a Lenovo LOQ (13th Gen Intel Core i7-13650HX + NVIDIA RTX 4060 Laptop GPU).

## System Overview
* **Distro / Init:** Gentoo Linux (`~amd64`, OpenRC, `default/linux/amd64/23.0/desktop/gnome` profile)
* **Kernel:** `7.2.11-cachyos` (with `7.2.11-gentoo-dist` fallback)
* **Boot Modes (`system/etc/grub.d/40_custom`):**
  1. **Normal Mode:** Intel UHD primary + RTX 4060 (`NVreg_DynamicPowerManagement=0x02` D3cold, `prime-run` offload)
  2. **VFIO Passthrough Mode:** Binds RTX 4060 (`10de:28e0,10de:22be`) to `vfio-pci` at boot for Windows 11 Gaming VM (`libvirt`/`QEMU`) while Hyprland runs purely on Intel iGPU
* **Desktop:** Hyprland (modular Lua config in `home/config/hypr/`) + `dshell` / Quickshell + `qt6ct` + custom rounded GTK 3/4 CSS
* **Tuning:** `zram-init` (8G `zstd` swap), `earlyoom`, `gamemode`, BBRv3 + CAKE qdisc + NVMe dirty-page tuning (`99-desktop.conf`), PipeWire RT limits, clean `portals.conf` (`hyprland;gtk`)

## Repository Layout
* `system/portage/` — `make.conf`, `world`, `package.*`, `repos.conf/`, `profile.txt`, `repositories.txt`
* `system/etc/` — `fstab`, `grub`, `40_custom`, `modprobe.d/`, `udev/rules.d/`, `sysctl.d/`, `security/limits.d/`, `conf.d/`, `env.d/`, `openrc-services.txt`
* `home/` — Sanitized user dotfiles, Hyprland Lua config, `dshell`/Quickshell, GTK/Qt themes, Win11 VFIO scripts/XMLs, custom `~/.local/bin` scripts, and `.desktop` overrides

## Usage
* **Update repo from live system:**
  ```bash
  ./sync.sh
  ```
* **Restore onto a fresh Gentoo install:**
  ```bash
  ./bootstrap.sh
  ```
*(Note: Secrets live in `~/.config/secrets.env` and are excluded from git; see `home/config/shell/secrets.env.example`.)*
