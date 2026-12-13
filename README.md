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

Prebuilt downloads are attached to the [GitHub Releases](https://github.com/DankerTV/drive-mount-for-cachyos/releases) page. On CachyOS, download the `.pkg.tar.zst` package and open it with CachyOS Package Installer, or install it from a terminal with `sudo pacman -U ./cachyos-automount-[0-9]*-x86_64.pkg.tar.zst`.

An x86_64 AppImage is also provided. Download the `.AppImage`, allow it to run in its file properties, then double-click it. It bundles the Qt interface, but still uses the host system’s systemd, `lsblk`, `pkexec`, and PolicyKit desktop prompt. It is aimed at CachyOS and recent systemd-based Linux desktops; because it is built on Arch Linux, it may not run on older distributions with an older glibc. It does not replace the CachyOS package for CachyOS Handheld.

## Files

- `main.cpp`, `Main.qml`, `CMakeLists.txt`: native Qt Quick application and touch interface.
- `cachyos-logo.svg`: unmodified CachyOS logo used as a platform identifier in the interface.
- `drive-mount.svg`: Drive Mount's own application icon.
- `apply-mount.sh`: privileged, narrowly scoped helper embedded into the app and invoked through `pkexec`.
- `cachyos-automount.desktop`: application menu launcher.
- `PKGBUILD`: local Arch/CachyOS package recipe.
- `.github/workflows/release.yml`: builds the Arch package and AppImage, then attaches them to tagged GitHub releases.

The interaction preview is in `automount-handheld-preview.html` in this folder. This package source has not been compiled or run on CachyOS in this Windows workspace.

## Branding

The interface includes the unmodified CachyOS logo from the [official CachyOS website repository](https://github.com/CachyOS/website/blob/develop/src/assets/images/logo.svg) to identify the intended platform. The logo is displayed at its original proportions beside a compatibility label. **Drive Mount is an independent community utility; it is not an official CachyOS app and is not endorsed by the CachyOS project.** CachyOS names, logos, and artwork remain the property of their respective rights holders. See the [CachyOS trademark policy](https://wiki.cachyos.org/policy/trademark_policy/).
