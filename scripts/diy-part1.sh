#!/usr/bin/env bash
set -euo pipefail

PACKAGES_COMMIT='3ac160fefb5d092515f91413bbb693fcb3346e9e'
LUCI_COMMIT='02dc01fb918480571be5fdd6e59b9024989c883c'
ROUTING_COMMIT='51ad619e8835494f958eb87c5a84ec365f2e6745'
TELEPHONY_COMMIT='92892fa285360b8981f62bf4e0a097e6449e7e33'
NIKKI_COMMIT='95d41dd74e78486c1232bfc28cda44ec27a70edc'

OPENCLASH_REPO='https://github.com/vernesong/OpenClash.git'
OPENCLASH_COMMIT='23896d2662a7d49fa870d37c5cda4b3247a35ae4'

# Replace moving feed branches with exact commits. OpenWrt's feeds script
# supports the URL^commit form and will not update a commit-pinned feed.
cat > feeds.conf.default <<EOF
src-git packages https://github.com/immortalwrt/packages.git^${PACKAGES_COMMIT}
src-git luci https://github.com/immortalwrt/luci.git^${LUCI_COMMIT}
src-git routing https://github.com/openwrt/routing.git^${ROUTING_COMMIT}
src-git telephony https://github.com/openwrt/telephony.git^${TELEPHONY_COMMIT}
src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki.git^${NIKKI_COMMIT}
EOF

# Pin and import only the OpenClash LuCI package.
rm -rf package/luci-app-openclash /tmp/OpenClash
git init -q /tmp/OpenClash
git -C /tmp/OpenClash remote add origin "${OPENCLASH_REPO}"
git -C /tmp/OpenClash fetch --depth=1 origin "${OPENCLASH_COMMIT}"
git -C /tmp/OpenClash checkout --detach FETCH_HEAD
test "$(git -C /tmp/OpenClash rev-parse HEAD)" = "${OPENCLASH_COMMIT}"
cp -a /tmp/OpenClash/luci-app-openclash package/luci-app-openclash
rm -rf /tmp/OpenClash

# Import the repository-local lightweight LuCI home package before defconfig.
rm -rf package/luci-app-litehome
cp -a ../custom-packages/luci-app-litehome package/luci-app-litehome
chmod 0755 package/luci-app-litehome/root/etc/uci-defaults/99-litehome-defaults
test -f package/luci-app-litehome/Makefile
test -f package/luci-app-litehome/htdocs/luci-static/resources/view/litehome/index.js
test -f package/luci-app-litehome/root/usr/share/luci/menu.d/luci-app-litehome.json

test -f package/luci-app-openclash/Makefile
grep -q "packages.git^${PACKAGES_COMMIT}" feeds.conf.default
grep -q "OpenWrt-nikki.git^${NIKKI_COMMIT}" feeds.conf.default

printf '%s\n' \
  "Pinned packages: ${PACKAGES_COMMIT}" \
  "Pinned luci: ${LUCI_COMMIT}" \
  "Pinned routing: ${ROUTING_COMMIT}" \
  "Pinned telephony: ${TELEPHONY_COMMIT}" \
  "Pinned Nikki: ${NIKKI_COMMIT}" \
  "Pinned OpenClash: ${OPENCLASH_COMMIT}"
