# RAX3000M NAND — audited 237 Linux 6.6 mt_wifi + OpenClash + Nikki + QuickStart + iStore + Android USBWAN

## Fixed and pinned baseline

- Source: `padavanonly/immortalwrt-mt798x-6.6`
- Source branch label: `openwrt-24.10-6.6`
- Source commit: `31d05c7d835d50f10597fbab0eab14258b2c17e7`
- Base config: `defconfig/mt7981-ax3000.config`
- Device: `cmcc_rax3000m` NAND
- Kernel: Linux 6.6
- Active Wi-Fi stack: MediaTek vendor `mt_wifi`
- Nikki provider: stable `mihomo-meta`
- OpenClash package: pinned commit
- All OpenWrt feeds: pinned commits
- QuickStart (nas_packages): pinned commit `c82c458b`
- QuickStart LuCI (nas_luci): pinned commit `52a5e559`
- iStore (istore): pinned commit `7c5c6979`

The RAX3000M upstream device profile normally adds the open-source
`kmod-mt7915e`/mt76 stack. This project removes those device-profile packages
so the firmware image does not carry both Wi-Fi stacks.

## Proxy coexistence

Both OpenClash and Nikki are installed and disabled on first boot.

The mutual-exclusion hooks run only after the selected service confirms that
it is enabled. Therefore, a disabled service being called during boot cannot
stop the active service.

Use:

```sh
proxy-switch status
proxy-switch openclash
proxy-switch nikki
proxy-switch off
```

OpenClash manages/downloads its own core under `/etc/openclash`; its core is
not baked into this image. Nikki uses the packaged stable `mihomo-meta`
provider exposed as `/usr/bin/mihomo`.

## Build gates

The workflow fails before or after compilation unless all of these hold:

- NAND RAX3000M is the only selected device;
- the eMMC target is absent;
- `mt_wifi`, HNAT and WARP are selected;
- OpenClash and Nikki are both selected;
- stable `mihomo-meta` is selected and `mihomo-alpha` is absent;
- mt76 packages are absent from the final image manifest;
- QuickStart, iStore, and rax3000m-custom are present;
- Android USB WAN drivers (RNDIS, CDC-ETHER, CDC-NCM) are present;
- iPhone tethering, USB Ethernet adapters, USB modems are absent;
- NAS/Docker/download services are absent;
- exactly one NAND sysupgrade image is produced;
- proxy mutual-exclusion hooks are after the enabled checks;
- all feed commits are pinned and verified.

## Artifact layout

- `firmware/`: normal NAND firmware, including one sysupgrade image
- `bootloader-do-not-flash-from-luci/`: boot-chain artifacts
- `metadata/`: final config, image manifest, logs and pinned revisions

Do not flash anything from the bootloader folder through LuCI.

## Default web interface

- Default theme: Argon.
- Default first LuCI page: **QuickStart** (lightweight dashboard).
- Application store: **iStore** (`luci-app-store`) is included.
- The dashboard reads existing `system` and `network.interface` ubus data only.
- QuickStart brings in disk management base dependencies (block-mount, lsblk,
  e2fsprogs, parted, smartmontools, mdadm) but does **not** enable Samba,
  MiniDLNA, Docker, or download clients.
- Default LAN management address and client gateway: `192.168.2.1/24`.

## Android USB WAN (tethering)

Supported: RNDIS, CDC Ethernet (ECM), CDC NCM.

Not supported: iPhone USB tethering, ASIX/RTL USB NICs, QMI/MBIM modems.

Usage:

```sh
# 1. Connect Android phone via USB and enable USB tethering on the phone.
# 2. Scan for the device:
usb-wan scan
# 3. Enable USB WAN (metric=20, wired WAN preferred):
usb-wan enable
# 4. Check status:
usb-wan status
# 5. Disable:
usb-wan disable
```

USB WAN is **manual only** — no hotplug auto-enable, no init.d service.
Wired WAN is never removed.

## Excluded packages

Samba, MiniDLNA, DiskMan, Docker, transmission, qbittorrent, Passwall,
HomeProxy, SSR-Plus, ZeroTier, Tailscale are all explicitly excluded.
