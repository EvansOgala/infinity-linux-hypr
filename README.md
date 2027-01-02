# Infinity Linux

[![Download infinity-linux](https://img.shields.io/sourceforge/dt/infinity-linux.svg)](https://sourceforge.net/projects/infinity-linux/files/latest/download)

<h2><b>Infinity Linux</b> is a lightweight Arch Linux-based distribution based on Ezarcher, built for <b>performance, freedom, and control.</b></h2><br />
<h3>The future is open.</h3>

[![Download infinity-linux](https://a.fsdn.com/con/app/sf-download-button)](https://sourceforge.net/projects/infinity-linux/files/latest/download)

## Features
- Hyprland desktop environment using the Quickshell UI and configuration from [EvansOgala/ArchEclipse](https://github.com/EvansOgala/ArchEclipse)
- ArchEclipse bar, launcher, panels, theming, and Hyprland integrations
- Calamares installer
- NetworkManager networking
- PipeWire audio stack
- Flatpak support
- Plasma Vault integration
- BIOS and UEFI boot modes
- Large software selection included in the live environment

See the [ArchEclipse keybindings](https://github.com/EvansOgala/ArchEclipse/blob/master/.config/hypr/config/bind.lua) for the current shortcuts. The separate [`dotfiles/`](dotfiles/) experiment is not included in the ISO while it is being stabilized.

## Repository Layout
- etc/            (System configuration, branding config)
- dotfiles/       (Experimental Quickshell config, not included in the ISO)
- usr/            (Wallpapers, icons, launchers, branding)
- grub/           (GRUB bootloader configuration)
- syslinux/       (BIOS bootloader configuration)
- efiboot/        (UEFI bootloader configuration(systemd-boot))
- opt/ezrepo/     (Local package repository)
- packages.x86_64 (Package list)
- profiledef.sh   (ArchISO profile configuration)
- steps.sh        (Automated build script)

<h2>WARNING: XZ compression is used here for the airootfs, so if ur processor can't handle xz, please switch to zstd.</h2>

## Requirements

### Build host:

- Arch Linux
- Root access

### Required packages:
```bash
sudo pacman -S archiso mkinitcpio-archiso
```

### Building

Clone the repository:
```bash
git clone https://github.com/EvansOgala/infinity-linux-hypr.git
cd infinity-linux-hypr
```
Run the build script:
```bash
sudo ./steps.sh
```
<b>The generated ISO will appear in:</b>

out/

### Boot Support

<b>Supported:</b>

- Legacy BIOS
- UEFI

### Desktop Environment

<b>Default desktop:</b>

- Hyprland

<b>Display manager:</b>

- SDDM

### Kernel

<b>Infinity Linux uses the normal Arch kernel.</b>

A specialized infinity linux kernel is coming soon.

### Verification

Generate checksums:
```bash
sha256sum *.iso > SHA256SUMS
```
<b>Verify:</b>
```bash
sha256sum -c SHA256SUMS
```
See LICENSE file for details.

<b>Send any bugs found to ripgoku831@gmail.com</b>

### Status

<b>Current status:</b>

**Experimental release. Hyprland may break with updates.**
