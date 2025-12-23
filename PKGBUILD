pkgname=mx-iso-template-arch
pkgver=1.0.0
pkgrel=1
pkgdesc="Arch ISO template for MX/antiX snapshot and remaster workflows"
arch=('any')
license=('GPL')
depends=('tar')

build() {
  "$startdir/build.sh" --arch --out "$srcdir/arch"
}

package() {
  install -Dm644 "$srcdir/arch/iso-template.tar.gz" \
    "$pkgdir/usr/lib/iso-template/arch/iso-template.tar.gz"

  install -Dm644 "$startdir/arch-iso-template/arch/README" \
    "$pkgdir/usr/share/doc/$pkgname/README.arch-layout"
}
