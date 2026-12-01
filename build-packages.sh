#!/usr/bin/env bash
set -euo pipefail

VERSION="1.0.0"
RELEASE="1"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DIST_DIR="${SCRIPT_DIR}/dist"

mkdir -p "${DIST_DIR}"

# 1. Build Debian/Ubuntu .deb and universal .tar.gz using pure Python + ar
python3 - "${SCRIPT_DIR}" "${DIST_DIR}" "${VERSION}" "${RELEASE}" <<'PY'
import io
import os
import subprocess
import sys
import tarfile
import tempfile

base, dist, ver, rel = sys.argv[1:5]

with tempfile.TemporaryDirectory() as tmp:
    data_tar = os.path.join(tmp, "data.tar.gz")
    with tarfile.open(data_tar, "w:gz") as tf:
        for d in [
            "./usr", "./usr/lib", "./usr/lib/cups", "./usr/lib/cups/filter",
            "./usr/share", "./usr/share/cups", "./usr/share/cups/model",
            "./usr/share/cups/model/sn", "./usr/share/cups/usb",
        ]:
            ti = tarfile.TarInfo(d)
            ti.type = tarfile.DIRTYPE
            ti.mode = 0o755
            ti.uid = ti.gid = 0
            ti.uname = ti.gname = "root"
            tf.addfile(ti)

        for src, dst, mode in [
            ("rastertosnailxpl-db401", "./usr/lib/cups/filter/rastertosnailxpl-db401", 0o755),
            ("SN-DB401.ppd", "./usr/share/cups/model/sn/SN-DB401.ppd", 0o644),
            ("99-db401.usb-quirks", "./usr/share/cups/usb/99-db401.usb-quirks", 0o644),
        ]:
            full = os.path.join(base, src)
            ti = tf.gettarinfo(full, arcname=dst)
            ti.mode = mode
            ti.uid = ti.gid = 0
            ti.uname = ti.gname = "root"
            with open(full, "rb") as f:
                tf.addfile(ti, f)

    control_text = f"""Package: db401-cups-driver
Version: {ver}-{rel}
Section: utils
Priority: optional
Architecture: all
Depends: cups, python3
Recommends: python3-pil
Maintainer: Wojtek Szyjka <kontakt@wojciechszyjka.pl>
Description: CUPS XPL driver, PPD, and USB quirks for SN/Vretti DB401
 Zero-dependency Python 3 CUPS raster-to-XPL filter, PPD, and USB quirks
 for the SN/Vretti DB401 (Zhuhai Poskey 2d37:8141) thermal label printer.
""".encode()

    post_script = """#!/bin/sh
set -e
if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet cups 2>/dev/null; then
    systemctl restart cups || true
elif [ -x /etc/init.d/cups ]; then
    /etc/init.d/cups restart || true
fi
""".encode()

    control_tar = os.path.join(tmp, "control.tar.gz")
    with tarfile.open(control_tar, "w:gz") as tf:
        for name, content, mode in [
            ("./control", control_text, 0o644),
            ("./postinst", post_script, 0o755),
            ("./postrm", post_script, 0o755),
        ]:
            ti = tarfile.TarInfo(name)
            ti.size = len(content)
            ti.mode = mode
            ti.uid = ti.gid = 0
            ti.uname = ti.gname = "root"
            tf.addfile(ti, io.BytesIO(content))

    deb_bin = os.path.join(tmp, "debian-binary")
    with open(deb_bin, "wb") as f:
        f.write(b"2.0\n")

    deb_out = os.path.join(dist, f"db401-cups-driver_{ver}-{rel}_all.deb")
    if os.path.exists(deb_out):
        os.remove(deb_out)
    subprocess.run(["ar", "rU", deb_out, deb_bin, control_tar, data_tar], check=True)
    os.chmod(deb_out, 0o644)

tgz_out = os.path.join(dist, f"db401-cups-driver-{ver}.tar.gz")
with tarfile.open(tgz_out, "w:gz") as tf:
    for fn in ["rastertosnailxpl-db401", "SN-DB401.ppd", "99-db401.usb-quirks", "install.sh", "README.md", "LICENSE"]:
        tf.add(os.path.join(base, fn), arcname=f"db401-cups-driver-{ver}/{fn}")
os.chmod(tgz_out, 0o644)
PY

# 2. Build Arch Linux package if makepkg is available
if command -v makepkg >/dev/null 2>&1; then
    (
        cd "${SCRIPT_DIR}"
        PKGDEST="${DIST_DIR}" makepkg -f --noconfirm --nodeps
        rm -rf pkg src
    )
fi

echo "Built packages in ${DIST_DIR}:"
ls -lh "${DIST_DIR}"
