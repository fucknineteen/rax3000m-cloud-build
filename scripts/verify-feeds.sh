#!/usr/bin/env bash
set -euo pipefail

check_feed() {
  local name="$1"
  local expected="$2"
  local actual

  test -d "feeds/${name}/.git"
  actual="$(git -C "feeds/${name}" rev-parse HEAD)"
  if [ "${actual}" != "${expected}" ]; then
    echo "ERROR: ${name} feed mismatch: expected ${expected}, got ${actual}"
    exit 1
  fi
  printf '%-10s %s\n' "${name}" "${actual}"
}

check_feed packages  '3ac160fefb5d092515f91413bbb693fcb3346e9e'
check_feed luci      '02dc01fb918480571be5fdd6e59b9024989c883c'
check_feed routing   '51ad619e8835494f958eb87c5a84ec365f2e6745'
check_feed telephony '92892fa285360b8981f62bf4e0a097e6449e7e33'
check_feed nikki     '95d41dd74e78486c1232bfc28cda44ec27a70edc'
