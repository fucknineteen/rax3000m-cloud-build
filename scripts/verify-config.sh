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

echo "Configuration contract verified."
