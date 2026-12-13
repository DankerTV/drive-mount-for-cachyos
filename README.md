# CachyOS Drive Mount

A touch-friendly native app for CachyOS Handheld. It uses a large, readable four-screen flow: choose a drive, choose where it appears, review, then finish. It follows the systemd mount-file method in the [official CachyOS automount instructions](https://wiki.cachyos.org/configuration/automount_with_fstab/) and leaves `/etc/fstab` alone.

## What it does

- Finds unmounted formatted partitions using `lsblk` and identifies them by UUID.
- Hides partitions that are already mounted, including the running system's root and boot partitions.
- Suggests a folder under `/mnt` based on the drive label; the user can edit it.
- Uses systemd `.mount` units, `nofail`, and the NTFS3 driver when the selected filesystem is NTFS.
- Requests one approval through the active desktop's PolicyKit prompt, validates the unit, then enables and starts it.

## Build and install on CachyOS

This source folder is not itself a compiled desktop app. To build a local package on CachyOS, copy the folder to the CachyOS device and run:

```bash
makepkg -si
```

The package manager will resolve build and runtime dependencies. After installation, launch **Drive Mount** from the application menu. The app requires CachyOS Handheld's KDE Plasma desktop session, a running systemd system, and the session's PolicyKit agent.

Prebuilt CachyOS packages are attached to the [GitHub Releases](https://github.com/DankerTV/drive-mount-for-cachyos/releases) page when a version is published. Download the `.pkg.tar.zst` asset and open it with CachyOS Package Installer, or install it from a terminal with `sudo pacman -U ./cachyos-automount-*.pkg.tar.zst`.

## Files

- `main.cpp`, `Main.qml`, `CMakeLists.txt`: native Qt Quick application and touch interface.
- `cachyos-logo.svg`: unmodified CachyOS logo used as a platform identifier in the interface.
- `apply-mount.sh`: privileged, narrowly scoped helper embedded into the app and invoked through `pkexec`.
- `cachyos-automount.desktop`: application menu launcher.
- `PKGBUILD`: local Arch/CachyOS package recipe.
- `.github/workflows/release.yml`: builds the Arch package and attaches it to tagged GitHub releases.

The interaction preview is in `automount-handheld-preview.html` in this folder. This package source has not been compiled or run on CachyOS in this Windows workspace.

## Branding

The interface includes the unmodified CachyOS logo from the [official CachyOS website repository](https://github.com/CachyOS/website/blob/develop/src/assets/images/logo.svg) to identify the intended platform. The logo is displayed at its original proportions beside a compatibility label. **Drive Mount is an independent community utility; it is not an official CachyOS app and is not endorsed by the CachyOS project.** CachyOS names, logos, and artwork remain the property of their respective rights holders. See the [CachyOS trademark policy](https://wiki.cachyos.org/policy/trademark_policy/).
