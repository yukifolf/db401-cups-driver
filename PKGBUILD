pkgname=db401-cups-driver
pkgver=1.0.0
pkgrel=1
pkgdesc="CUPS XPL driver, PPD, and USB quirks for SN/Vretti DB401 thermal label printer"
arch=('any')
url="https://localhost"
license=('MIT')
depends=('cups' 'python')
optdepends=('python-pillow: Floyd-Steinberg dithering support')
install=db401-cups-driver.install
source=('rastertosnailxpl-db401' 'SN-DB401.ppd' '99-db401.usb-quirks')
sha256sums=('SKIP' 'SKIP' 'SKIP')

package() {
    install -Dm755 "${srcdir}/rastertosnailxpl-db401" "${pkgdir}/usr/lib/cups/filter/rastertosnailxpl-db401"
    install -Dm644 "${srcdir}/SN-DB401.ppd" "${pkgdir}/usr/share/cups/model/sn/SN-DB401.ppd"
    install -Dm644 "${srcdir}/99-db401.usb-quirks" "${pkgdir}/usr/share/cups/usb/99-db401.usb-quirks"
}
