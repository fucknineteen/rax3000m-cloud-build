# RAX3000M NAND — audited 237 Linux 6.6 mt_wifi + OpenClash + Nikki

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
- exactly one NAND sysupgrade image is produced;
- proxy mutual-exclusion hooks are after the enabled checks.

## Artifact layout

- `firmware/`: normal NAND firmware, including one sysupgrade image
- `bootloader-do-not-flash-from-luci/`: boot-chain artifacts
- `metadata/`: final config, image manifest, logs and pinned revisions

Do not flash anything from the bootloader folder through LuCI.

## Lightweight web interface

- Default theme: Argon.
- Default first LuCI page: `luci-app-litehome`.
- The dashboard reads existing `system` and `network.interface` ubus data only.
- It installs no init script and starts no additional daemon.
- Default LAN management address and client gateway: `192.168.2.1/24`.
- iStore, QuickStart, disk manager and NAS service packages are explicitly excluded.
