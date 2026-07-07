#!/usr/bin/env bash
set -euo pipefail

PACKAGES_COMMIT='3ac160fefb5d092515f91413bbb693fcb3346e9e'
LUCI_COMMIT='02dc01fb918480571be5fdd6e59b9024989c883c'
ROUTING_COMMIT='51ad619e8835494f958eb87c5a84ec365f2e6745'
TELEPHONY_COMMIT='92892fa285360b8981f62bf4e0a097e6449e7e33'
NIKKI_COMMIT='95d41dd74e78486c1232bfc28cda44ec27a70edc'

OPENCLASH_REPO='https://github.com/vernesong/OpenClash.git'
OPENCLASH_COMMIT='23896d2662a7d49fa870d37c5cda4b3247a35ae4'

NAS_PACKAGES_COMMIT='c82c458b61e531d85524099c6864b0641e7e866a'
NAS_LUCI_COMMIT='52a5e5596757aa26f5d027c2fcd6eb784a5ed3f6'
ISTORE_COMMIT='7c5c69796fd9798610a56a80e1895aa9033e1e6c'

# Replace moving feed branches with exact commits. OpenWrt's feeds script
# supports the URL^commit form and will not update a commit-pinned feed.
cat > feeds.conf.default <<EOF
src-git packages https://github.com/immortalwrt/packages.git^${PACKAGES_COMMIT}
src-git luci https://github.com/immortalwrt/luci.git^${LUCI_COMMIT}
src-git routing https://github.com/openwrt/routing.git^${ROUTING_COMMIT}
src-git telephony https://github.com/openwrt/telephony.git^${TELEPHONY_COMMIT}
src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki.git^${NIKKI_COMMIT}
src-git nas_packages https://github.com/linkease/nas-packages.git^${NAS_PACKAGES_COMMIT}
src-git nas_luci https://github.com/linkease/nas-packages-luci.git^${NAS_LUCI_COMMIT}
src-git istore https://github.com/linkease/istore.git^${ISTORE_COMMIT}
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

# Copy the rax3000m-custom package into the OpenWrt tree.
rm -rf package/rax3000m-custom
cp -a ../custom-packages/rax3000m-custom package/rax3000m-custom
test -f package/rax3000m-custom/Makefile

test -f package/luci-app-openclash/Makefile
grep -q "packages.git^${PACKAGES_COMMIT}" feeds.conf.default
grep -q "OpenWrt-nikki.git^${NIKKI_COMMIT}" feeds.conf.default
grep -q "nas-packages.git^${NAS_PACKAGES_COMMIT}" feeds.conf.default
grep -q "nas-packages-luci.git^${NAS_LUCI_COMMIT}" feeds.conf.default
grep -q "istore.git^${ISTORE_COMMIT}" feeds.conf.default

printf '%s\n' \
  "Pinned packages: ${PACKAGES_COMMIT}" \
  "Pinned luci: ${LUCI_COMMIT}" \
  "Pinned routing: ${ROUTING_COMMIT}" \
  "Pinned telephony: ${TELEPHONY_COMMIT}" \
  "Pinned Nikki: ${NIKKI_COMMIT}" \
  "Pinned OpenClash: ${OPENCLASH_COMMIT}" \
  "Pinned nas_packages: ${NAS_PACKAGES_COMMIT}" \
  "Pinned nas_luci: ${NAS_LUCI_COMMIT}" \
  "Pinned istore: ${ISTORE_COMMIT}"
