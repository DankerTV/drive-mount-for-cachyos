pkgname=cachyos-automount
pkgver=0.1.6
pkgrel=1
pkgdesc='Touch-friendly drive automount setup for CachyOS Handheld'
arch=('x86_64')
url='https://wiki.cachyos.org/configuration/automount_with_fstab/'
license=('MIT')
depends=('qt6-base' 'qt6-declarative' 'qt6-svg' 'systemd' 'util-linux' 'polkit')
makedepends=('cmake' 'ninja' 'gcc')
source=('CMakeLists.txt' 'main.cpp' 'Main.qml' 'apply-mount.sh' 'cachyos-automount.desktop' 'cachyos-logo.svg' 'drive-mount.svg')
sha256sums=('SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP' 'SKIP')

build() {
  cmake -S "$srcdir" -B "$srcdir/build" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
  cmake --build "$srcdir/build"
}

package() {
  DESTDIR="$pkgdir" cmake --install "$srcdir/build"
}
