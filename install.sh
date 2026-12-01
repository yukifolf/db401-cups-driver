#!/bin/sh
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

if [ "$(id -u)" -ne 0 ]; then
    echo "Please run as root (e.g. sudo $0)" >&2
    exit 1
fi

if [ "${1:-}" = "--uninstall" ]; then
    rm -f /usr/lib/cups/filter/rastertosnailxpl-db401
    rm -f /usr/share/cups/model/sn/SN-DB401.ppd
    rm -f /usr/share/cups/usb/99-db401.usb-quirks
    echo "Uninstalled db401-cups-driver."
else
    install -Dm755 "${SCRIPT_DIR}/rastertosnailxpl-db401" /usr/lib/cups/filter/rastertosnailxpl-db401
    install -Dm644 "${SCRIPT_DIR}/SN-DB401.ppd" /usr/share/cups/model/sn/SN-DB401.ppd
    install -Dm644 "${SCRIPT_DIR}/99-db401.usb-quirks" /usr/share/cups/usb/99-db401.usb-quirks
    echo "Installed db401-cups-driver."
fi

if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet cups 2>/dev/null; then
    systemctl restart cups
elif command -v rc-service >/dev/null 2>&1 && rc-service cupsd status >/dev/null 2>&1; then
    rc-service cupsd restart
elif [ -x /etc/init.d/cups ]; then
    /etc/init.d/cups restart || true
fi
