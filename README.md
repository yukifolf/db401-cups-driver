# db401-cups-driver

Zero-dependency Linux CUPS driver for the **SN / Vretti DB401** (`2d37:8141`, Zhuhai Poskey, `CMD:XPL`) thermal label printer.

Works on any CPU architecture (`x86_64`, `aarch64`/Raspberry Pi, etc.) and any Linux distribution or LXC container with CUPS and Python 3.8+.

## Why this exists

The vendor `printer-driver-sn` Linux package does not work with the DB401 (`MFG:SN;CMD:XPL;MDL:DB401;CLS:PRINTER;`) out of the box because:

1. No `SN-DB401.ppd` is shipped (all bundled PPDs target `TSPL2`, whereas the DB401 `2d37:8141` firmware speaks `XPL`).
2. The vendor `rastertosnailxpl` binary dumps rendered pages to `/var/spool/cups/tmp/xpv6data/` instead of writing them to stdout for CUPS.
3. `rastertosnailxpl` converts `MaxMediaWidth` from points to millimeters and then subtracts image width in pixels, producing a negative left-padding offset (`-43` bytes) that corrupts heap memory and truncates rows.
4. The vendor USB quirk includes `soft-reset`, which resets the USB interface immediately after data transfer completes—cutting off the bottom ~10 mm of the label and preventing the feed to the tear bar.

This repository replaces the closed-source binary with a clean, self-contained Python 3 CUPS raster-to-XPL filter (`rastertosnailxpl-db401`), a matching PPD (`SN-DB401.ppd`), and the fixed USB quirk (`99-db401.usb-quirks`).

## Installation

### Option 1: Universal installer (any distro / LXC container)

```bash
git clone https://github.com/<your-username>/db401-cups-driver.git
cd db401-cups-driver
sudo ./install.sh
```

To uninstall:

```bash
sudo ./install.sh --uninstall
```

### Option 2: Debian / Ubuntu (`.deb`)

Download the `.deb` from Releases or build it locally with `./build-packages.sh`, then:

```bash
sudo apt install ./dist/db401-cups-driver_1.0.0-1_all.deb
```

### Option 3: Arch Linux (`PKGBUILD`)

```bash
makepkg -si
```

## Adding the printer in CUPS

1. Find your printer's USB URI:
   ```bash
   lpinfo -v | grep usb
   ```
2. Add and enable the queue:
   ```bash
   sudo lpadmin -p DB401 -E -v "usb://SN/DB401?serial=YOUR_SERIAL" -P /usr/share/cups/model/sn/SN-DB401.ppd
   ```
   Or add it through the CUPS web UI at `http://localhost:631` under **SN → DB401**.

## Proxmox / LXC container setup

1. Pass USB device `2d37:8141` into the LXC container (e.g. Proxmox UI: **CT → Resources → Add → Device Passthrough**, or allow cgroup `c 189:* rwm` and bind-mount `/dev/bus/usb`).
2. If the host kernel's `usblp` module claims the printer and blocks CUPS inside the container, unload/blacklist `usblp` on the host (`modprobe -r usblp`).
3. Inside the container, install `cups` and `python3`, install this package, and add the printer with `lpadmin` as shown above.

## Building packages locally

```bash
./build-packages.sh
```

Generates packages in `dist/`:
- `db401-cups-driver_1.0.0-1_all.deb` (Debian / Ubuntu)
- `db401-cups-driver-1.0.0-1-any.pkg.tar.zst` (Arch Linux, when `makepkg` is present)
- `db401-cups-driver-1.0.0.tar.gz` (universal tarball)

## License

MIT
