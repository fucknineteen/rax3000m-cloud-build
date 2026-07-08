#!/usr/bin/env bash
set -euo pipefail

BASE_DEFCONFIG='defconfig/mt7981-ax3000.config'

if [ ! -f "${BASE_DEFCONFIG}" ]; then
  echo "ERROR: required 237 MT7981 defconfig not found: ${BASE_DEFCONFIG}"
  exit 1
fi

cp "${BASE_DEFCONFIG}" .config

# Keep the proven MT7981 vendor-driver options, but deselect every device
# except the NAND RAX3000M target.
python3 - <<'PY'
from pathlib import Path
import re

path = Path(".config")
lines = path.read_text(encoding="utf-8").splitlines()
out = []

device_patterns = (
    re.compile(r"^(CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_[A-Za-z0-9_.+-]+)=y$"),
    re.compile(r"^(CONFIG_TARGET_mediatek_filogic_DEVICE_[A-Za-z0-9_.+-]+)=y$"),
)

for line in lines:
    for pattern in device_patterns:
        match = pattern.match(line)
        if match:
            out.append(f"# {match.group(1)} is not set")
            break
    else:
        out.append(line)

out.append("CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_cmcc_rax3000m=y")
path.write_text("\n".join(out) + "\n", encoding="utf-8")
PY

set_y() {
  local symbol="$1"
  sed -i \
    -e "/^CONFIG_${symbol}=.*/d" \
    -e "/^# CONFIG_${symbol} is not set$/d" \
    .config
  printf 'CONFIG_%s=y\n' "${symbol}" >> .config
}

set_unset() {
  local symbol="$1"
  sed -i \
    -e "/^CONFIG_${symbol}=.*/d" \
    -e "/^# CONFIG_${symbol} is not set$/d" \
    .config
  printf '# CONFIG_%s is not set\n' "${symbol}" >> .config
}

set_string() {
  local symbol="$1"
  local value="$2"
  sed -i \
    -e "/^CONFIG_${symbol}=.*/d" \
    -e "/^# CONFIG_${symbol} is not set$/d" \
    .config
  printf 'CONFIG_%s="%s"\n' "${symbol}" "${value}" >> .config
}

# Build-system acceleration.
set_y CCACHE

# The upstream RAX3000M profile adds the open-source mt76 driver and its
# firmware by default. Remove those device-profile packages so the image contains
# only the selected MediaTek mt_wifi vendor stack.
set_string \
  TARGET_DEVICE_PACKAGES_mediatek_filogic_DEVICE_cmcc_rax3000m \
  "-kmod-mt7915e -kmod-mt7981-firmware -mt7981-wo-firmware"

# LuCI and the MediaTek MT7981 vendor Wi-Fi management stack.
for symbol in \
  PACKAGE_luci \
  PACKAGE_luci-ssl \
  PACKAGE_luci-compat \
  PACKAGE_luci-i18n-base-zh-cn \
  PACKAGE_luci-i18n-firewall-zh-cn \
  PACKAGE_luci-app-mtwifi-cfg \
  PACKAGE_luci-i18n-mtwifi-cfg-zh-cn \
  PACKAGE_mtwifi-cfg \
  PACKAGE_kmod-mt_wifi
do
  set_y "${symbol}"
done

# Argon theme + QuickStart + iStore.
for symbol in \
  PACKAGE_luci-theme-argon \
  PACKAGE_luci-app-argon-config \
  PACKAGE_quickstart \
  PACKAGE_luci-app-quickstart \
  PACKAGE_luci-app-store \
  PACKAGE_rax3000m-custom
do
  set_y "${symbol}"
done

# Firewall4/nftables foundation shared by Nikki and OpenClash.
for symbol in \
  PACKAGE_firewall4 \
  PACKAGE_dnsmasq-full \
  PACKAGE_ip-full \
  PACKAGE_kmod-inet-diag \
  PACKAGE_kmod-nft-socket \
  PACKAGE_kmod-nft-tproxy \
  PACKAGE_kmod-nft-nat \
  PACKAGE_kmod-tun \
  PACKAGE_kmod-dummy
do
  set_y "${symbol}"
done
set_unset PACKAGE_dnsmasq

# Nikki and its packaged Mihomo core.
for symbol in \
  PACKAGE_nikki \
  PACKAGE_luci-app-nikki \
  PACKAGE_luci-i18n-nikki-zh-cn \
  PACKAGE_mihomo-meta \
  PACKAGE_yq
do
  set_y "${symbol}"
done

# OpenClash and explicit runtime dependencies.
for symbol in \
  PACKAGE_luci-app-openclash \
  PACKAGE_bash \
  PACKAGE_ca-bundle \
  PACKAGE_ca-certificates \
  PACKAGE_curl \
  PACKAGE_wget-ssl \
  PACKAGE_coreutils-nohup \
  PACKAGE_ruby \
  PACKAGE_ruby-yaml \
  PACKAGE_unzip
do
  set_y "${symbol}"
done

# LuCI luci-ssl uses the mbedTLS ustream backend.
set_y PACKAGE_libustream-mbedtls
set_unset PACKAGE_libustream-openssl
set_unset PACKAGE_libustream-wolfssl

# QuickStart hard dependencies (must remain enabled).
for symbol in \
  PACKAGE_shadow-utils \
  PACKAGE_mount-utils \
  PACKAGE_block-mount \
  PACKAGE_lsblk \
  PACKAGE_e2fsprogs \
  PACKAGE_parted \
  PACKAGE_smartmontools \
  PACKAGE_mdadm \
  PACKAGE_ip-full \
  PACKAGE_bash \
  PACKAGE_taskd \
  PACKAGE_luci-lib-taskd \
  PACKAGE_luci-lib-xterm
do
  set_y "${symbol}"
done

# Basic maintenance and diagnostics.
for symbol in \
  PACKAGE_luci-app-ttyd \
  PACKAGE_luci-i18n-ttyd-zh-cn \
  PACKAGE_openssh-sftp-server \
  PACKAGE_nano \
  PACKAGE_htop \
  PACKAGE_tcpdump \
  PACKAGE_iperf3 \
  PACKAGE_traceroute \
  PACKAGE_bind-dig \
  PACKAGE_ethtool
do
  set_y "${symbol}"
done

# USB WAN support: Android tethering drivers only.
for symbol in \
  PACKAGE_kmod-usb-core \
  PACKAGE_kmod-usb2 \
  PACKAGE_kmod-usb3 \
  PACKAGE_kmod-usb-xhci-hcd \
  PACKAGE_kmod-usb-net \
  PACKAGE_kmod-usb-net-rndis \
  PACKAGE_kmod-usb-net-cdc-ether \
  PACKAGE_kmod-usb-net-cdc-ncm \
  PACKAGE_usbutils
do
  set_y "${symbol}"
done

# Forbidden USB drivers (iPhone tethering, standalone USB NICs, modems).
for symbol in \
  PACKAGE_kmod-usb-net-ipheth \
  PACKAGE_usbmuxd \
  PACKAGE_libimobiledevice-utils \
  PACKAGE_kmod-usb-net-asix \
  PACKAGE_kmod-usb-net-asix-ax88179 \
  PACKAGE_kmod-usb-net-rtl8152 \
  PACKAGE_kmod-usb-net-qmi-wwan \
  PACKAGE_kmod-usb-net-cdc-mbim \
  PACKAGE_uqmi \
  PACKAGE_umbim \
  PACKAGE_modemmanager
do
  set_unset "${symbol}"
done

# Use the stable Mihomo provider only.
set_unset PACKAGE_mihomo-alpha

# Remove unrelated proxy, DNS, QoS UI and heavy application stacks.
for symbol in \
  PACKAGE_luci-app-passwall \
  PACKAGE_luci-app-passwall2 \
  PACKAGE_luci-app-ssr-plus \
  PACKAGE_luci-app-homeproxy \
  PACKAGE_luci-app-mosdns \
  PACKAGE_luci-app-adguardhome \
  PACKAGE_luci-app-turboacc-mtk \
  PACKAGE_luci-i18n-turboacc-mtk-zh-cn \
  PACKAGE_luci-app-eqos-mtk \
  PACKAGE_luci-i18n-eqos-mtk-zh-cn \
  PACKAGE_luci-app-wrtbwmon \
  PACKAGE_luci-app-diskman \
  PACKAGE_luci-app-samba4 \
  PACKAGE_samba4-server \
  PACKAGE_luci-app-minidlna \
  PACKAGE_minidlna \
  PACKAGE_luci-app-docker \
  PACKAGE_dockerd \
  PACKAGE_luci-app-lucky \
  PACKAGE_luci-app-aria2 \
  PACKAGE_luci-app-qbittorrent \
  PACKAGE_luci-app-transmission \
  PACKAGE_luci-app-zerotier \
  PACKAGE_luci-app-tailscale
do
  set_unset "${symbol}"
done
