#!/usr/bin/env bash
set -euo pipefail

require() {
  local pattern="$1"
  local description="$2"
  if ! grep -Eq "${pattern}" .config; then
    echo "ERROR: missing ${description}"
    exit 1
  fi
}

forbid() {
  local pattern="$1"
  local description="$2"
  if grep -Eq "${pattern}" .config; then
    echo "ERROR: forbidden ${description}"
    exit 1
  fi
}

require '^CONFIG_TARGET_mediatek=y$' 'MediaTek target'
require '^CONFIG_TARGET_mediatek_mt7981=y$|^CONFIG_TARGET_mediatek_filogic=y$' 'MT7981/Filogic subtarget'
require '^CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_cmcc_rax3000m=y$|^CONFIG_TARGET_mediatek_filogic_DEVICE_cmcc_rax3000m=y$' 'RAX3000M NAND target'
forbid '^CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_cmcc_rax3000m-emmc=y$|^CONFIG_TARGET_mediatek_filogic_DEVICE_cmcc_rax3000m-emmc=y$' 'RAX3000M eMMC target'

require '^CONFIG_TARGET_DEVICE_PACKAGES_mediatek_filogic_DEVICE_cmcc_rax3000m="-kmod-mt7915e -kmod-mt7981-firmware -mt7981-wo-firmware"$' 'closed-driver-only RAX3000M profile package override'

selected_other_devices="$(
  grep -E '^CONFIG_TARGET(_DEVICE)?_mediatek_filogic_DEVICE_.*=y$' .config \
    | grep -v 'DEVICE_cmcc_rax3000m=y$' \
    || true
)"
if [ -n "${selected_other_devices}" ]; then
  echo "ERROR: unexpected additional device targets selected:"
  printf '%s\n' "${selected_other_devices}"
  exit 1
fi

require '^CONFIG_LINUX_6_6=y$' 'Linux 6.6'
require '^CONFIG_MTK_CHIP_MT7981=y$' 'MT7981 vendor driver selection'
require '^CONFIG_MTK_MT_WIFI=(y|m)$' 'MediaTek mt_wifi vendor driver'
require '^CONFIG_MTK_WIFI_DRIVER=y$' 'MediaTek vendor Wi-Fi stack'
require '^CONFIG_PACKAGE_kmod-mt_wifi=y$' 'kmod-mt_wifi package'
require '^CONFIG_PACKAGE_luci-app-mtwifi-cfg=y$' 'MTWiFi LuCI app'
require '^CONFIG_PACKAGE_luci-theme-argon=y$' 'Argon LuCI theme'
require '^CONFIG_PACKAGE_luci-app-argon-config=y$' 'Argon theme configuration app'
require '^CONFIG_PACKAGE_kmod-mediatek_hnat=y$' 'MediaTek HNAT module'
require '^CONFIG_PACKAGE_kmod-warp=y$' 'MediaTek WARP module'
require '^CONFIG_WARP_CHIPSET="mt7981"$' 'MT7981 WARP target'
forbid '^CONFIG_PACKAGE_kmod-mt7915e=y$' 'open-source mt76 PCI Wi-Fi driver'

require '^CONFIG_PACKAGE_firewall4=y$' 'Firewall4'
require '^CONFIG_PACKAGE_dnsmasq-full=y$' 'dnsmasq-full'
forbid '^CONFIG_PACKAGE_dnsmasq=y$' 'standard dnsmasq alongside dnsmasq-full'
require '^CONFIG_PACKAGE_luci-app-openclash=y$' 'OpenClash'
require '^CONFIG_PACKAGE_nikki=y$' 'Nikki service'
require '^CONFIG_PACKAGE_luci-app-nikki=y$' 'Nikki LuCI app'
require '^CONFIG_PACKAGE_mihomo-meta=y$' 'stable Mihomo provider'
forbid '^CONFIG_PACKAGE_mihomo-alpha=y$' 'Mihomo alpha provider'
require '^CONFIG_PACKAGE_libustream-mbedtls=y$' \
  'libustream mbedTLS backend required by luci-ssl'
forbid '^CONFIG_PACKAGE_libustream-openssl=y$' \
  'libustream OpenSSL backend alongside mbedTLS'
forbid '^CONFIG_PACKAGE_libustream-wolfssl=y$' \
  'libustream wolfSSL backend alongside mbedTLS'

libustream_backend_count="$(
  grep -Ec \
    '^CONFIG_PACKAGE_libustream-(mbedtls|openssl|wolfssl)=y$' \
    .config \
    || true
)"
if [ "${libustream_backend_count}" -ne 1 ]; then
  echo "ERROR: exactly one libustream SSL backend must be selected."
  grep -E \
    '^CONFIG_PACKAGE_libustream-(mbedtls|openssl|wolfssl)=y$' \
    .config \
    || true
  exit 1
fi

forbid '^CONFIG_PACKAGE_luci-app-passwall=y$' 'Passwall'
forbid '^CONFIG_PACKAGE_luci-app-passwall2=y$' 'Passwall2'
forbid '^CONFIG_PACKAGE_luci-app-homeproxy=y$' 'HomeProxy'
forbid '^CONFIG_PACKAGE_luci-app-ssr-plus=y$' 'SSR Plus'
forbid '^CONFIG_PACKAGE_luci-app-turboacc-mtk=y$' 'TurboACC MTK'

# QuickStart and iStore must be enabled.
require '^CONFIG_PACKAGE_quickstart=y$' 'QuickStart backend'
require '^CONFIG_PACKAGE_luci-app-quickstart=y$' 'QuickStart LuCI app'
require '^CONFIG_PACKAGE_luci-app-store=y$' 'iStore LuCI app'
require '^CONFIG_PACKAGE_rax3000m-custom=y$' 'RAX3000M custom package'

# luci-compat required.
require '^CONFIG_PACKAGE_luci-compat=y$' 'luci-compat'

# Taskd required.
require '^CONFIG_PACKAGE_taskd=y$' 'taskd service'
require '^CONFIG_PACKAGE_luci-lib-taskd=y$' 'luci-lib-taskd'

# USB WAN drivers required.
require '^CONFIG_PACKAGE_kmod-usb-core=y$' 'kmod-usb-core'
require '^CONFIG_PACKAGE_kmod-usb-net=y$' 'kmod-usb-net'
require '^CONFIG_PACKAGE_kmod-usb-net-rndis=y$' 'kmod-usb-net-rndis'
require '^CONFIG_PACKAGE_kmod-usb-net-cdc-ether=y$' 'kmod-usb-net-cdc-ether'
require '^CONFIG_PACKAGE_kmod-usb-net-cdc-ncm=y$' 'kmod-usb-net-cdc-ncm'
require '^CONFIG_PACKAGE_usbutils=y$' 'usbutils'

# Forbidden packages.
forbid '^CONFIG_PACKAGE_luci-app-litehome=y$' 'LiteHome (must be removed)'
forbid '^CONFIG_PACKAGE_luci-app-diskman=y$' 'disk manager LuCI app'
forbid '^CONFIG_PACKAGE_luci-app-samba4=y$' 'Samba LuCI app'
forbid '^CONFIG_PACKAGE_samba4-server=y$' 'Samba server'
forbid '^CONFIG_PACKAGE_luci-app-minidlna=y$' 'MiniDLNA LuCI app'
forbid '^CONFIG_PACKAGE_minidlna=y$' 'MiniDLNA service'
forbid '^CONFIG_PACKAGE_luci-app-docker=y$' 'Docker LuCI app'
forbid '^CONFIG_PACKAGE_dockerd=y$' 'Docker daemon'

# Forbidden USB drivers.
forbid '^CONFIG_PACKAGE_kmod-usb-net-ipheth=y$' 'iPhone USB tethering'
forbid '^CONFIG_PACKAGE_usbmuxd=y$' 'usbmuxd'
forbid '^CONFIG_PACKAGE_libimobiledevice-utils=y$' 'libimobiledevice-utils'
forbid '^CONFIG_PACKAGE_kmod-usb-net-asix=y$' 'ASIX USB ethernet'
forbid '^CONFIG_PACKAGE_kmod-usb-net-asix-ax88179=y$' 'ASIX AX88179'
forbid '^CONFIG_PACKAGE_kmod-usb-net-rtl8152=y$' 'RTL8152 USB ethernet'
forbid '^CONFIG_PACKAGE_kmod-usb-net-qmi-wwan=y$' 'QMI WWAN'
forbid '^CONFIG_PACKAGE_kmod-usb-net-cdc-mbim=y$' 'CDC MBIM'
forbid '^CONFIG_PACKAGE_uqmi=y$' 'uqmi'
forbid '^CONFIG_PACKAGE_umbim=y$' 'umbim'
forbid '^CONFIG_PACKAGE_modemmanager=y$' 'ModemManager'

# File gates: rax3000m-custom package.
test -f package/rax3000m-custom/Makefile
test -x package/rax3000m-custom/files/usr/bin/usb-wan
test -x package/rax3000m-custom/files/etc/uci-defaults/99-rax3000m-defaults

# usb-wan content checks.
grep -Fq "rndis_host" \
  package/rax3000m-custom/files/usr/bin/usb-wan
grep -Fq "cdc_ether" \
  package/rax3000m-custom/files/usr/bin/usb-wan
grep -Fq "cdc_ncm" \
  package/rax3000m-custom/files/usr/bin/usb-wan
grep -Fq "metric='20'" \
  package/rax3000m-custom/files/usr/bin/usb-wan
grep -Fq "network.lan.ipaddr='192.168.2.1'" \
  package/rax3000m-custom/files/etc/uci-defaults/99-rax3000m-defaults

# Verify no forbidden USB drivers referenced in usb-wan.
if grep -Fq "ipheth" package/rax3000m-custom/files/usr/bin/usb-wan; then
  echo "ERROR: usb-wan must not reference ipheth"; exit 1
fi
if grep -Fq "asix" package/rax3000m-custom/files/usr/bin/usb-wan; then
  echo "ERROR: usb-wan must not reference asix"; exit 1
fi
if grep -Fq "ax88179" package/rax3000m-custom/files/usr/bin/usb-wan; then
  echo "ERROR: usb-wan must not reference ax88179"; exit 1
fi
if grep -Fq "r8152" package/rax3000m-custom/files/usr/bin/usb-wan; then
  echo "ERROR: usb-wan must not reference r8152"; exit 1
fi

# Verify proxy-switch guards intact.
python3 - <<'PY'
from pathlib import Path

oc = Path("package/luci-app-openclash/root/etc/init.d/openclash").read_text()
nk = Path("package/feeds/nikki/nikki/files/nikki.init").read_text()

assert "proxy-switch prestart openclash" in oc
assert "proxy-switch prestart nikki" in nk
assert oc.index("proxy-switch prestart openclash") > oc.index("OpenClash Now Disabled")
assert nk.index("proxy-switch prestart nikki") > nk.index('log "App" "Disabled."')
PY

test -x files/usr/bin/proxy-switch
test -x files/etc/uci-defaults/99-proxy-coexist-defaults

# Hard verification: libxcrypt --disable-werror must be present exactly once.
grep -Fq -- '--disable-werror' \
  feeds/packages/libs/libxcrypt/Makefile

test "$(grep -Fc -- '--disable-werror' \
  feeds/packages/libs/libxcrypt/Makefile)" -eq 1

echo "Configuration contract verified."
