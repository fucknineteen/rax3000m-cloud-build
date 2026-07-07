#!/usr/bin/env bash
set -euo pipefail

mkdir -p files
cp -a ../files/. files/
chmod 0755 files/usr/bin/proxy-switch
chmod 0755 files/etc/uci-defaults/99-proxy-coexist-defaults

# Insert the mutual-exclusion guard only AFTER each service confirms it is
# enabled. A disabled frontend must never stop the active frontend at boot.
python3 - <<'PY'
from pathlib import Path

openclash = Path("package/luci-app-openclash/root/etc/init.d/openclash")
nikki = Path("package/feeds/nikki/nikki/files/nikki.init")

for path in (openclash, nikki):
    if not path.exists():
        raise SystemExit(f"Required init script not found: {path}")

oc_text = openclash.read_text(encoding="utf-8")
oc_marker = "proxy-switch prestart openclash"
oc_anchor = (
    '   enable=$(uci_get_config "enable")\n'
    '   [ "$enable" != "1" ] && LOG_WARN "OpenClash Now Disabled, Need Start From Luci Page, Exit..." && SLOG_CLEAN && exit 0\n'
)
oc_guard = (
    '   [ "${PROXY_SWITCH_BYPASS:-0}" = "1" ] || '
    '/usr/bin/proxy-switch prestart openclash || return 1\n'
)
if oc_marker not in oc_text:
    if oc_anchor not in oc_text:
        raise SystemExit("OpenClash enabled-check anchor changed; refusing unsafe patch.")
    oc_text = oc_text.replace(oc_anchor, oc_anchor + oc_guard, 1)
    openclash.write_text(oc_text, encoding="utf-8")

nikki_text = nikki.read_text(encoding="utf-8")
nikki_marker = "proxy-switch prestart nikki"
nikki_anchor = (
    '\tconfig_get_bool enabled "config" "enabled" 0\n'
    '\tif [ "$enabled" = 0 ]; then\n'
    '\t\tlog "App" "Disabled."\n'
    '\t\tlog "App" "Exit."\n'
    '\t\treturn\n'
    '\tfi\n'
)
nikki_guard = (
    '\t[ "${PROXY_SWITCH_BYPASS:-0}" = "1" ] || '
    '/usr/bin/proxy-switch prestart nikki || return 1\n'
)
if nikki_marker not in nikki_text:
    if nikki_anchor not in nikki_text:
        raise SystemExit("Nikki enabled-check anchor changed; refusing unsafe patch.")
    nikki_text = nikki_text.replace(nikki_anchor, nikki_anchor + nikki_guard, 1)
    nikki.write_text(nikki_text, encoding="utf-8")

# Prove guards are after disabled checks, not before them.
oc_text = openclash.read_text(encoding="utf-8")
nikki_text = nikki.read_text(encoding="utf-8")
if oc_text.index(oc_marker) < oc_text.index('OpenClash Now Disabled'):
    raise SystemExit("Unsafe OpenClash guard position.")
if nikki_text.index(nikki_marker) < nikki_text.index('log "App" "Disabled."'):
    raise SystemExit("Unsafe Nikki guard position.")

print("Installed safe post-enabled-check coexistence guards.")
PY

# Compatibility fix: disable -Werror for libxcrypt to avoid
# -Werror=format-nonliteral triggered by OpenWrt Fortify stdio wrappers.
python3 - <<'PY'
from pathlib import Path

path = Path("feeds/packages/libs/libxcrypt/Makefile")

if not path.is_file():
    raise SystemExit(f"ERROR: missing {path}")

text = path.read_text(encoding="utf-8")

marker = "--disable-werror"
anchor = """CONFIGURE_ARGS += \\
\t--disable-shared \\
"""

if marker not in text:
    if text.count(anchor) != 1:
        raise SystemExit(
            "ERROR: libxcrypt CONFIGURE_ARGS anchor changed; refusing patch"
        )

    text = text.replace(
        anchor,
        """CONFIGURE_ARGS += \\
\t--disable-werror \\
\t--disable-shared \\
""",
        1,
    )

    path.write_text(text, encoding="utf-8")

if text.count(marker) != 1:
    raise SystemExit(
        f"ERROR: expected one --disable-werror, found {text.count(marker)}"
    )

print("Applied libxcrypt --disable-werror compatibility fix.")
PY

mkdir -p files/etc
cat > files/etc/build-profile <<'EOF'
profile=RAX3000M-NAND-237-6.6-OpenClash-Nikki-Argon-QuickStart-iStore-Android-USBWAN
source_commit=31d05c7d835d50f10597fbab0eab14258b2c17e7
soc=MT7981
wifi_driver=mt_wifi
mihomo_provider=mihomo-meta
proxy_frontends=OpenClash,Nikki
runtime_policy=single-active
default_state=both-disabled
ui_theme=argon
ui_home=quickstart
ui_background_daemon=none
default_lan_ipv4=192.168.2.1/24
EOF
